# frozen_string_literal: true

require_relative 'test_helper'
require 'tmpdir'

class AuditResponsiveBudgetTest < Minitest::Test
  def setup
    @directory = Dir.mktmpdir('abqari-image-budget')
    @site = Struct.new(:output_dir).new(@directory)
    @findings = []
  end

  def teardown
    FileUtils.rm_rf(@directory)
  end

  def asset(name, bytes)
    file = File.join(@directory, name)
    FileUtils.mkdir_p(File.dirname(file))
    File.binwrite(file, 'x' * bytes)
    "/#{name}"
  end

  def audit(html)
    File.write(File.join(@directory, 'index.html'), html)
    Abqari::Audit::Performance.new(@site, @findings).run
    @findings
  end

  def test_picture_alternatives_are_not_added_to_fallbacks
    html = 3.times.map do |i|
      fallback = asset("#{i}/photo.jpg", 400_000)
      small = asset("#{i}/photo-400.webp", 30_000)
      large = asset("#{i}/photo-1200.webp", 200_000)
      avif = asset("#{i}/photo.avif", 150_000)
      %(<picture><source type="image/avif" srcset="#{avif} 1200w"><source type="image/webp" srcset="#{small} 400w, #{large} 1200w"><img src="#{fallback}"></picture>)
    end.join
    findings = audit(html)
    assert_empty findings.reject { |finding| finding[:severity] == 'info' }
    assert findings.any? { |finding| finding[:message].include?('Fallback image budget is 1.2 MB') }
  end

  def test_largest_rendition_not_smallest_thumbnail_controls_budget
    small = asset('small.webp', 5_000)
    large = asset('large.webp', 1_100_000)
    fallback = asset('fallback.jpg', 10_000)
    findings = audit(%(<picture><source srcset='#{small} 400w, #{large} 1200w'><img src='#{fallback}'></picture>))
    assert findings.any? { |f| f[:message].include?('Image rendition budget') && f[:severity] == 'warn' }
    assert findings.any? { |f| f[:message].include?('Image /large.webp') && f[:severity] == 'error' }
  end

  def test_distinct_directories_are_not_collapsed_by_basename
    html = 3.times.map { |i| %(<img src="#{asset("#{i}/hero.jpg", 400_000)}">) }.join
    assert audit(html).any? { |f| f[:message].include?('Image rendition budget') && f[:severity] == 'warn' }
  end

  def test_plain_img_srcset_and_repeated_images
    small = asset('small.webp', 60_000)
    large = asset('large.webp', 600_000)
    fallback = asset('fallback.jpg', 100_000)
    html = %(<img src="#{fallback}" srcset="#{small} 1x, #{large} 2x">) * 2
    refute audit(html).any? { |f| f[:message].include?('Image rendition budget') }
  end

  def test_external_sources_fall_back_to_local_budget_and_do_not_fetch
    fallback = asset('fallback.jpg', 3_100_000)
    findings = audit(%(<picture><source srcset="https://example.invalid/image.webp 800w"><img src="#{fallback}"></picture>))
    assert findings.any? { |f| f[:message].include?('Image rendition budget') && f[:severity] == 'error' }
  end

  def test_query_and_escaped_asset_url_are_sized
    url = asset('a&b.webp', 1_200_000).gsub('&', '&amp;')
    assert audit(%(<img src="#{url}?v=1#image">)).any? { |f| f[:severity] == 'error' }
  end
end
