# frozen_string_literal: true

require 'set'

module Abqari
  class Audit
    # A link to a profile or another page does not by itself load a resource.
    class Privacy < Rule
      def run
        site_host = host_for(@site.config['url'])
        return unless site_host

        seen = Set.new

        html_files.each do |file|
          url  = page_url(file)
          html = File.read(file, encoding: 'UTF-8')

          Html.document(html).css('[src], link[href], object[data], video[poster]').each do |node|
            if node.name == 'link'
              next if (node['rel'].to_s.downcase.split & %w[stylesheet icon preload modulepreload prefetch manifest]).empty?
            end
            external_url = node['src'] || node['href'] || node['data'] || node['poster']
            next unless external_url&.match?(%r{\A(?:https?:)?//}i)

            ext_host = host_for(external_url)
            next if ext_host.nil? || ext_host == site_host

            key = "#{url}|#{external_url}"
            next if seen.include?(key)

            seen << key
            add(category: 'privacy', severity: 'info', location: url,
                message: "External resource loaded: #{external_url}",
                suggestion: 'Consider self-hosting to avoid third-party tracking')
          end
        end
      end
    end
  end
end
