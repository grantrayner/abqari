# frozen_string_literal: true

require 'cgi'

module Abqari
  class Audit
    # Performance rule. Flags pages whose total image payload would
    # punish a mobile visitor — the most common cause of bad Lighthouse
    # scores on otherwise-clean static sites.
    #
    # Two thresholds, both per-page:
    #   - Sum the largest local rendition per image element, selecting
    #     responsive sources when present and fallback src otherwise.
    #     Warn over 1 MB, error over 3 MB. This includes lazy images;
    #     it is an asset budget, not measured initial network transfer.
    #   - Single-image bytes. A 5 MB hero in an otherwise-light page
    #     defeats the whole pipeline. Warn at 500 KB, error at 1 MB.
    #
    # Skip pages with no images entirely. Redirect stubs are skipped.
    class Performance < Rule
      PAGE_TOTAL_WARN  = 1_000_000  # 1 MB
      PAGE_TOTAL_ERROR = 3_000_000  # 3 MB
      SINGLE_WARN      = 500_000    # 500 KB
      SINGLE_ERROR     = 1_000_000  # 1 MB

      def run
        html_files.each do |file|
          html = File.read(file, encoding: 'UTF-8')
          next if html =~ /<meta\s+http-equiv=["']refresh/i

          url = page_url(file)
          groups = image_groups(html)
          next if groups.empty?

          fallbacks = local_images(html.scan(/<img\b[^>]*>/i).filter_map { |tag| attribute(tag, 'src') })
          sizes = (groups.flatten + fallbacks).uniq.filter_map { |path| size_for(path) }
          flag_heavy_singles(url, sizes)
          # One rendition is fetched per picture. Use the largest available
          # source as a conservative budget, not a sum of mutually exclusive
          # formats or an optimistic smallest-thumbnail estimate.
          total = groups.uniq.sum do |paths|
            paths.filter_map { |path| size_for(path)&.last }.max || 0
          end
          flag_heavy_page_total(url, total)
          fallback_total = fallbacks.sum { |path| size_for(path).last }
          if fallback_total >= PAGE_TOTAL_WARN && fallback_total != total
            add(category: 'perf', severity: 'info', location: url,
                message: "Fallback image budget is #{format_kb(fallback_total)}; responsive sources are audited separately",
                suggestion: 'Review legacy-browser support and compare actual image requests at supported viewport sizes.')
          end
        end
      end

      private

      # Scope alternatives to their element: identical basenames in different
      # directories can be unrelated photos. Plain img srcset is responsive too.
      def image_groups(html)
        html.scan(%r{<picture\b[^>]*>.*?</picture>|<img\b[^>]*>}im).filter_map do |element|
          sources = element.scan(/<source\b[^>]*>/i).flat_map { |tag| srcset_urls(tag) }
          images = element.scan(/<img\b[^>]*>/i)
          responsive = sources + images.flat_map { |tag| srcset_urls(tag) }
          local = local_images(responsive)
          # Do not claim a local byte budget for remote-only alternatives. The
          # fallback is still useful when the picture has no local sources.
          local = local_images(images.filter_map { |tag| attribute(tag, 'src') }) if local.empty?
          local unless local.empty?
        end
      end

      def attribute(tag, name)
        match = tag.match(/(?:\A|\s)#{name}\s*=\s*(["'])(.*?)\1/im)
        match && CGI.unescapeHTML(match[2])
      end

      def srcset_urls(tag)
        value = attribute(tag, 'srcset')
        return [] unless value

        value.split(',').filter_map { |candidate| candidate.strip.split(/\s+/).first }
      end

      def local_images(urls)
        urls.uniq.reject { |url| url.empty? || url.start_with?('http:', 'https:', '//', 'data:', '#') }
            .select { |url| size_for(url) }
      end

      def size_for(url)
        path = File.join(@site.output_dir, url.split(/[?#]/, 2).first.sub(%r{\A/}, ''))
        return nil unless File.exist?(path) && File.file?(path)

        [url, File.size(path)]
      end

      def flag_heavy_singles(page_url, sizes)
        sizes.each do |url, bytes|
          severity = if bytes >= SINGLE_ERROR    then 'error'
                     elsif bytes >= SINGLE_WARN  then 'warn'
                     end
          next unless severity

          add(category: 'perf', severity: severity, location: page_url,
              message: "Image #{url} is #{format_kb(bytes)} (over the #{severity == 'error' ? '1 MB' : '500 KB'} threshold)",
              suggestion: "Enable `images.optimise: true` in config/site.yml and rebuild, " \
                          "or pre-compress this asset. AVIF at quality 50 typically saves 60–80% on photos.")
        end
      end

      def flag_heavy_page_total(page_url, total)
        severity = if total >= PAGE_TOTAL_ERROR  then 'error'
                   elsif total >= PAGE_TOTAL_WARN then 'warn'
                   end
        return unless severity

        threshold = severity == 'error' ? '3 MB' : '1 MB'
        add(category: 'perf', severity: severity, location: page_url,
            message: "Image rendition budget on this page is #{format_kb(total)} (over #{threshold})",
            suggestion: 'Reduce image dimensions or compression size. This is a conservative full-page rendition budget; measure actual requests at supported viewport sizes too.')
      end

      def format_kb(bytes)
        if bytes >= 1_000_000
          format('%.1f MB', bytes / 1_000_000.0)
        else
          format('%d KB', bytes / 1_000.0)
        end
      end
    end
  end
end
