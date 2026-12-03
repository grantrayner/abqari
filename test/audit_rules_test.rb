# frozen_string_literal: true

require_relative 'test_helper'
require 'tmpdir'

# Per-rule audit spec. Builds tiny synthetic HTML pages and confirms the
# right Audit rule fires (or doesn't). Without this, a refactor of the
# audit checks can silently stop matching and the operator only
# discovers it when a real regression slips past review.
#
# Each rule is invoked directly (`Audit::SEO.new(site, findings).run`)
# against a tmpdir output_dir so the test is hermetic — no full site
# build required.
class AuditRulesTest < Minitest::Test
  HTML_OK_TITLE = 'A page'
  HTML_OK_DESC  = 'A description that is comfortably under the recommended length.'

  def setup
    @tmpdir   = Dir.mktmpdir('abqari-audit-rules')
    @site     = build_site_stub(@tmpdir)
    @findings = []
  end

  def teardown
    FileUtils.rm_rf(@tmpdir)
  end

  def build_site_stub(output)
    site = Object.new
    site.define_singleton_method(:output_dir) { output }
    site.define_singleton_method(:site_root)  { output }
    site.define_singleton_method(:config) do
      { 'url' => 'https://example.test' }
    end
    site.define_singleton_method(:env) { :production }
    site.define_singleton_method(:taxonomy_pages) { [] }
    site.define_singleton_method(:all_pages) { [] }
    site
  end

  def write_page(rel_path, html)
    path = File.join(@tmpdir, rel_path)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, html)
    path
  end

  def page(title: HTML_OK_TITLE, description: HTML_OK_DESC, body: '<h1>Hi</h1>',
           og_image: '/share.png', extras: '')
    desc_tag = description ? %(<meta name="description" content="#{description}">) : ''
    og_tag   = og_image ? %(<meta property="og:image" content="#{og_image}">) : ''
    <<~HTML
      <!doctype html>
      <html><head>
      <title>#{title}</title>
      #{desc_tag}
      #{og_tag}
      #{extras}
      </head>
      <body>
      <a class="skip-link" href="#main-content">Skip to content</a>
      <main id="main-content" tabindex="-1">
      #{body}
      </main>
      </body></html>
    HTML
  end

  def run_seo
    Abqari::Audit::SEO.new(@site, @findings).run
  end

  def run_a11y
    Abqari::Audit::A11y.new(@site, @findings).run
  end

  def findings_for(category)
    @findings.select { |f| f[:category] == category }
  end

  # --- SEO --------------------------------------------------------------

  def test_missing_meta_description_is_flagged
    write_page('a/index.html', page(description: nil))
    run_seo
    msgs = findings_for('seo').map { |f| f[:message] }
    assert_includes msgs, 'Missing meta description'
  end

  def test_overlong_title_is_flagged
    long = 'x' * 80
    write_page('a/index.html', page(title: long))
    run_seo
    msgs = findings_for('seo').map { |f| f[:message] }
    assert msgs.any? { |m| m.start_with?('Title is ') && m.include?('chars') },
           "expected an overlong-title finding, got: #{msgs.inspect}"
  end

  def test_title_and_description_length_are_advisory
    write_page('a/index.html', page(title: 'x' * 80, description: 'y' * 180))
    run_seo
    lengths = findings_for('seo').select { |f| f[:message].match?(/\A(?:Title|Description) is /) }
    assert_equal 2, lengths.size
    assert lengths.all? { |f| f[:severity] == 'info' }
  end

  def test_html_entities_count_as_readable_characters
    write_page('a/index.html', page(title: '&amp;' * 20, description: '&amp;' * 40))
    run_seo
    refute findings_for('seo').any? { |f| f[:message].match?(/\A(?:Title|Description) is /) }
  end

  def test_duplicate_titles_are_flagged
    write_page('a/index.html', page(title: 'Same'))
    write_page('b/index.html', page(title: 'Same'))
    run_seo
    msgs = findings_for('seo').map { |f| f[:message] }
    assert msgs.any? { |m| m.include?('Duplicate title') && m.include?('"Same"') },
           "expected a duplicate-title finding, got: #{msgs.inspect}"
  end

  def test_missing_og_image_is_info_level
    write_page('a/index.html', page(og_image: nil))
    run_seo
    og_findings = findings_for('seo').select { |f| f[:message].include?('og:image') }
    refute_empty og_findings
    assert_equal 'info', og_findings.first[:severity]
  end

  def test_workshop_without_event_jsonld_is_flagged
    write_page('workshops/intro/index.html', page) # no Event JSON-LD
    run_seo
    msgs = findings_for('seo').map { |f| f[:message] }
    assert_includes msgs, 'Workshop has no Event JSON-LD'
  end

  def test_workshop_with_event_jsonld_is_not_flagged
    extras = %(<script type="application/ld+json">{"@type":"Event","name":"Intro"}</script>)
    write_page('workshops/intro/index.html', page(extras: extras))
    run_seo
    msgs = findings_for('seo').map { |f| f[:message] }
    refute_includes msgs, 'Workshop has no Event JSON-LD'
  end

  def test_collection_listings_do_not_require_item_structured_data
    archive = Struct.new(:url, :collection).new('/publications/archive/', nil)
    book_index = Struct.new(:url, :collection).new('/books/backlist/', nil)
    series = Struct.new(:url).new('/workshops/series/crisis-programme/')
    @site.define_singleton_method(:all_pages) { [archive, book_index, series] }
    [archive, book_index, series].each do |listing|
      write_page("#{listing.url.delete_prefix('/')}index.html",
                 page(title: listing.url, description: nil))
    end

    run_seo

    messages = findings_for('seo').map { |finding| finding[:message] }
    refute_includes messages, 'Publication has no Book JSON-LD'
    refute_includes messages, 'Workshop has no Event JSON-LD'
    assert_equal 3, messages.count('Missing meta description'),
                 'Other SEO checks must still run on listings'
  end

  def test_collection_items_named_like_listings_still_require_structured_data
    book = Struct.new(:url, :collection).new('/publications/archive/', 'publications')
    workshop = Struct.new(:url, :collection).new('/workshops/series/', 'workshops')
    @site.define_singleton_method(:all_pages) { [book, workshop] }
    [book, workshop].each do |item|
      write_page("#{item.url.delete_prefix('/')}index.html", page(title: item.url))
    end

    run_seo

    messages = findings_for('seo').map { |finding| finding[:message] }
    assert_includes messages, 'Publication has no Book JSON-LD'
    assert_includes messages, 'Workshop has no Event JSON-LD'
  end

  def test_publication_with_book_jsonld_is_not_flagged
    extras = %(<script type="application/ld+json">{"@type":"Book","name":"Field guide"}</script>)
    write_page('publications/field-guide/index.html', page(extras: extras))
    run_seo
    refute findings_for('seo').any? { |finding| finding[:message] == 'Publication has no Book JSON-LD' }
  end

  def test_redirect_stubs_are_skipped
    redirect = <<~HTML
      <!doctype html>
      <meta http-equiv="refresh" content="0; url=/elsewhere/">
    HTML
    write_page('old/index.html', redirect)
    run_seo
    # Redirect stub has no title / no description; the audit should skip
    # it entirely rather than emit a description-missing finding.
    assert_empty findings_for('seo')
  end

  # --- Accessibility ----------------------------------------------------

  def test_image_without_alt_is_flagged_as_error
    body = '<img src="/cat.jpg">'
    write_page('a/index.html', page(body: body))
    run_a11y
    img_findings = findings_for('a11y').select { |f| f[:message].include?('alt') }
    refute_empty img_findings
    assert_equal 'error', img_findings.first[:severity]
    assert_includes img_findings.first[:message], '/cat.jpg'
  end

  def test_image_with_alt_is_not_flagged
    body = '<img src="/cat.jpg" alt="A cat">'
    write_page('a/index.html', page(body: body))
    run_a11y
    img_findings = findings_for('a11y').select { |f| f[:message].include?('alt') }
    assert_empty img_findings
  end

  def test_multiple_h1_elements_are_flagged
    body = '<h1>One</h1><h1>Two</h1>'
    write_page('a/index.html', page(body: body))
    run_a11y
    msgs = findings_for('a11y').map { |f| f[:message] }
    assert msgs.any? { |m| m.include?('<h1>') && m.include?('found') },
           "expected multiple-h1 finding, got: #{msgs.inspect}"
  end

  def test_missing_skip_link_is_flagged
    # Build a page without the skip-link.
    html = <<~HTML
      <!doctype html>
      <html><head>
      <title>X</title>
      <meta name="description" content="Y">
      </head>
      <body>
      <main id="main-content" tabindex="-1"><h1>X</h1></main>
      </body></html>
    HTML
    write_page('a/index.html', html)
    run_a11y
    msgs = findings_for('a11y').map { |f| f[:message] }
    assert_includes msgs, 'Missing skip-to-content link'
  end

  def test_missing_main_landmark_is_flagged
    html = <<~HTML
      <!doctype html>
      <html><head>
      <title>X</title>
      <meta name="description" content="Y">
      </head>
      <body>
      <a class="skip-link" href="#main-content">Skip</a>
      <h1>X</h1>
      </body></html>
    HTML
    write_page('a/index.html', html)
    run_a11y
    msgs = findings_for('a11y').map { |f| f[:message] }
    assert msgs.any? { |m| m.include?('Missing <main') },
           "expected missing-main finding, got: #{msgs.inspect}"
  end

  # --- Content: series_position ----------------------------------------
  #
  # All three findings share one failure mode: the page builds, renders
  # correctly in isolation, and appears on its series index — but
  # `Site#series_sibling` can't see it, so prev/next silently skips it.
  # Nothing else in the build surfaces that, which is the whole reason
  # these are audit findings rather than build warnings.

  def fake_page(url:, collection: 'lessons', series: 'Module 1', position: 1)
    frontmatter = {}
    frontmatter['series'] = series if series
    frontmatter['series_position'] = position unless position.nil?

    page = Object.new
    page.define_singleton_method(:url) { url }
    page.define_singleton_method(:collection) { collection }
    page.define_singleton_method(:frontmatter) { frontmatter }
    page
  end

  def run_content(pages)
    site = build_site_stub(@tmpdir)
    site.define_singleton_method(:posts) { [] }
    site.define_singleton_method(:posts_by_term) { |_term| {} }
    site.define_singleton_method(:all_pages) { pages }
    Abqari::Audit::Content.new(site, @findings).run
    findings_for('content')
  end

  def test_well_ordered_series_produces_no_content_findings
    findings = run_content([
                             fake_page(url: '/lessons/a/', position: 1),
                             fake_page(url: '/lessons/b/', position: 2),
                             fake_page(url: '/lessons/c/', position: 3)
                           ])
    assert_empty findings
  end

  def test_quoted_series_position_is_flagged_as_a_warning
    findings = run_content([fake_page(url: '/lessons/a/', position: '3')])
    assert_equal 1, findings.size
    assert_equal 'warn', findings.first[:severity]
    assert_equal '/lessons/a/', findings.first[:location]
    assert_match(/not an Integer/, findings.first[:message])
    assert_match(/String/, findings.first[:message])
  end

  def test_float_series_position_is_flagged
    findings = run_content([fake_page(url: '/lessons/a/', position: 1.5)])
    assert_equal 1, findings.size
    assert_match(/not an Integer/, findings.first[:message])
  end

  def test_series_without_a_position_is_flagged_as_info
    findings = run_content([fake_page(url: '/lessons/a/', position: nil)])
    assert_equal 1, findings.size
    assert_equal 'info', findings.first[:severity]
    assert_match(/no series_position/, findings.first[:message])
  end

  def test_duplicate_positions_are_flagged_on_every_sharer
    findings = run_content([
                             fake_page(url: '/lessons/a/', position: 2),
                             fake_page(url: '/lessons/b/', position: 2)
                           ])
    assert_equal 2, findings.size
    assert_equal %w[/lessons/a/ /lessons/b/], findings.map { |f| f[:location] }.sort
    findings.each do |finding|
      assert_equal 'warn', finding[:severity]
      assert_match(/shared with 1 other page\b/, finding[:message])
    end
  end

  def test_duplicate_positions_pluralise_the_sharer_count
    findings = run_content([
                             fake_page(url: '/lessons/a/', position: 2),
                             fake_page(url: '/lessons/b/', position: 2),
                             fake_page(url: '/lessons/c/', position: 2)
                           ])
    assert_equal 3, findings.size
    assert_match(/shared with 2 other pages/, findings.first[:message])
  end

  def test_same_position_in_different_collections_is_not_a_duplicate
    # Series are scoped per collection — matching how the series
    # taxonomies and Site#series_sibling scope. A lesson and a post that
    # happen to share a `series:` value are independent runs.
    findings = run_content([
                             fake_page(url: '/lessons/a/', collection: 'lessons', position: 1),
                             fake_page(url: '/guides/a/',  collection: 'posts',   position: 1)
                           ])
    assert_empty findings
  end

  def test_same_position_in_different_series_is_not_a_duplicate
    findings = run_content([
                             fake_page(url: '/lessons/a/', series: 'Module 1', position: 1),
                             fake_page(url: '/lessons/b/', series: 'Module 2', position: 1)
                           ])
    assert_empty findings
  end

  def test_pages_outside_a_series_are_ignored
    findings = run_content([
                             fake_page(url: '/lessons/a/', series: nil, position: nil),
                             fake_page(url: '/lessons/b/', series: '  ', position: nil)
                           ])
    assert_empty findings
  end

  def test_pages_without_a_collection_are_ignored
    findings = run_content([fake_page(url: '/about/', collection: nil, position: '3')])
    assert_empty findings
  end

  # --- count / severity surface ----------------------------------------

  def test_count_filters_by_severity
    audit = Abqari::Audit.new(@site)
    audit.findings << { category: 'seo', severity: 'error', location: '/x/', message: 'fake error' }
    audit.findings << { category: 'seo', severity: 'warn',  location: '/x/', message: 'fake warn' }
    audit.findings << { category: 'seo', severity: 'info',  location: '/x/', message: 'fake info' }

    assert_equal 1, audit.count(at_least: 'error')
    assert_equal 2, audit.count(at_least: 'warn')
    assert_equal 3, audit.count(at_least: 'info')
  end

  def test_count_rejects_unknown_severity
    audit = Abqari::Audit.new(@site)
    assert_raises(ArgumentError) { audit.count(at_least: 'critical') }
  end
end
