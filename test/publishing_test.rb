# frozen_string_literal: true

require_relative 'test_helper'
require 'abqari/importers'
require 'abqari/importers/cli'
require 'abqari/audit'

class PublishingTest < Minitest::Test
  def setup
    @old = ENV.to_h
    @dir = Dir.mktmpdir
    ENV['ABQARI_SITE_ROOT'] = @dir
    ENV['ABQARI_OUTPUT_DIR'] = File.join(@dir, '_site')
    write('config/site.yml', "title: Original\nurl: https://www.example.com\n")
    write('content/index.md', "---\ntitle: Home\n---\nWelcome")
    @site = Abqari::Site.new
    @findings = []
  end

  def teardown
    ENV.replace(@old)
    FileUtils.rm_rf(@dir)
  end

  def write(path, body)
    path = File.join(@dir, path)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, body)
    path
  end

  def test_import_through_production
    %w[ghost-sample.json substack-sample].each do |sample|
      source = File.join(__dir__, 'importers', 'fixtures', sample)
      capture_io do
        assert Abqari::Importers::CLI.run([sample.split('-').first, source, '--keep-remote'], site_root: @dir)
      end
    end
    @site.build
    assert File.exist?(File.join(@dir, '_site/posts/hello-ghost/index.html'))
    %w[feed.xml feed.json sitemap.xml].each do |name|
      refute_match(/members-only|paid-post|Subscriber-only content|For members\./, File.read(File.join(@dir, '_site', name)))
    end
    assert_empty Dir[File.join(@dir, '**', '{paid-post,members-only}')]
  end

  def test_starter_address_and_previously_imported_content
    write('content/posts/article/index.md', "---\ntitle: Article\nvisibility: members\n---\nText")
    @site.build
    Abqari::Audit::Content.new(@site, @findings).run
    assert @findings.any? { |f| f[:severity] == 'warn' && f[:message].include?('example.com') }
    assert @findings.any? { |f| f[:severity] == 'error' && f[:location] == '/posts/article/' }
  end

  def test_editing_a_post_refreshes_its_listing
    write('content/posts/index.md', "---\ntitle: Posts\nlayout: listing\n---\n")
    write('app/views/layouts/listing.html.erb', '<main><%= site.posts.first.title %></main>')
    path = write('content/posts/article/index.md', "---\ntitle: Original title\n---\nText")
    @site.build
    listing = File.join(@dir, '_site/posts/index.html')
    assert_includes File.read(listing), 'Original title'
    File.write(path, "---\ntitle: New title\n---\nText")
    Abqari::Server.new(@site).send(:rebuild, [path])
    assert_includes File.read(listing), 'New title'
  end

  def test_preview_refreshes_config_and_removes_deleted_pages
    path = write('content/about.md', "---\ntitle: About\n---\nText")
    @site.build
    File.delete(path)
    config = write('config/site.yml', "title: Updated\nurl: https://example.org\n")
    Abqari::Server.new(@site).send(:rebuild, [path, config])
    refute File.exist?(File.join(@dir, '_site/about/index.html'))
    assert_includes File.read(File.join(@dir, '_site/index.html')), 'Updated'
  end

  def test_links_are_distinct_from_automatic_loads
    write('_site/index.html', '<a href="https://outside.test/go">Go</a><link rel="me" href="https://profile.test/"><img src="https://cdn.test/image">')
    Abqari::Audit::Privacy.new(@site, @findings).run
    assert_equal 1, @findings.size
    assert_includes @findings.first[:message], 'cdn.test'
  end

  def test_ordinary_builds_never_broadcast
    Abqari::Syndication::Dispatcher.stub(:new, ->(*) { flunk 'unexpected network sender' }) do
      @site.build
    end
  end

  def test_scanner_distinguishes_missing_malformed_and_clean
    ENV['PATH'] = File.join(@dir, 'tools')
    rule = Abqari::Audit::Dependencies.new(@site, @findings)
    rule.send(:check_security_advisories)
    assert_match(/skipped/, @findings.pop[:message])
    tool = write('tools/bundle-audit', "#!/bin/sh\necho unexpected\n")
    File.chmod(0o755, tool)
    rule.send(:check_security_advisories)
    assert_equal 'error', @findings.pop[:severity]
    File.write(tool, "#!/bin/sh\necho '#{JSON.dump(results: [])}'\n")
    rule.send(:check_security_advisories)
    assert_empty @findings
  end

  def test_advisories_are_grouped_by_package_and_identifier
    row = { type: 'unpatched_gem', gem: { name: 'example', version: '1.0' },
            advisory: { id: 'GHSA-example', title: 'Test', url: 'https://example.org',
                        patched_versions: ['>= 2'], criticality: 'high' } }
    tool = write('tools/bundle-audit', "#!/bin/sh\necho '#{JSON.dump(results: [row, row])}'\nexit 1\n")
    File.chmod(0o755, tool)
    ENV['PATH'] = File.dirname(tool)
    Abqari::Audit::Dependencies.new(@site, @findings).send(:check_security_advisories)
    assert_equal 1, @findings.size
    assert_includes @findings.first[:message], 'GHSA-example'
  end

  def test_notifications_require_a_successful_build_and_unchanged_posts
    ENV['ABQARI_STATE_DIR'] = File.join(@dir, 'state')
    assert_raises(Abqari::UserError) { @site.notify_published! }
    article = write('content/posts/story/index.md', "---\ntitle: Story\ndate: 2024-01-01\n---\nStory")
    @site.build
    fresh = Abqari::Site.new
    fresh.notify_published!
    assert_equal 1, fresh.posts.size
    File.utime(Time.now + 60, Time.now + 60, article)
    assert_raises(Abqari::UserError) { Abqari::Site.new.notify_published! }
  end

  def test_the_security_policy_covers_the_current_release
    minor = Abqari::VERSION.split('.').first(2).join('.')
    assert_includes File.read(File.join(Abqari::ROOT, 'SECURITY.md')), "| #{minor}.x | Yes |"
  end

  def test_dependency_scanner_failure_is_visible
    tool = write('tools/bundle-audit', "#!/bin/sh\nexit 2\n")
    File.chmod(0o755, tool)
    ENV['PATH'] = File.dirname(tool)
    Abqari::Audit::Dependencies.new(@site, @findings).send(:check_security_advisories)
    assert_equal 'error', @findings.first&.dig(:severity)
  end
end
