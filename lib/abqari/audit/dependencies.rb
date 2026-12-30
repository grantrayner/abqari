# frozen_string_literal: true

require 'json'
require 'open3'

module Abqari
  class Audit
    # Dependency rule. Two sub-checks:
    #   - bundler-audit for known CVE advisories
    #   - `bundle outdated` for behind-latest gems
    #
    # Both run inside `Dir.chdir(@site.site_root)` so they target the
    # consuming site's Gemfile.lock when abqari is consumed as a gem.
    class Dependencies < Rule
      def run
        Dir.chdir(@site.site_root) do
          check_security_advisories
          check_outdated_gems
        end
      end

      private

      def check_security_advisories
        unless command_available?('bundle-audit')
          add(category: 'deps', severity: 'info', location: 'system',
              message: 'Security check skipped because bundler-audit is missing',
              suggestion: 'Run bundle add bundler-audit --group development and try again.')
          return
        end

        # The database update prints progress before the one-line JSON report.
        # A failed update or unreadable report is never a clean result.
        output, _, status = Open3.capture3('bundle-audit', 'check', '--update', '--format', 'json')
        results = JSON.parse(output.lines.last.to_s).fetch('results')
        return scanner_failed unless results.is_a?(Array)
        return if status.success? && results.empty?
        return scanner_failed unless status.exitstatus == 1 && results.any?

        # Binary gems appear once per platform in a cross-platform lockfile.
        results.uniq { |item| [item.dig('gem', 'name'), item.dig('gem', 'version'), item.dig('advisory', 'id')] }.each do |item|
          return scanner_failed unless item.fetch('type') == 'unpatched_gem'

          gem = item.fetch('gem')
          advisory = item.fetch('advisory')
          name = gem.fetch('name')
          label = "#{name} #{gem.fetch('version')} (#{advisory.fetch('id')})"
          versions = advisory.fetch('patched_versions').join(' or ')
          add(category: 'deps', severity: cve_severity(advisory['criticality']),
              location: 'Gemfile.lock', message: "#{label} — #{advisory.fetch('title')}",
              suggestion: "Run `bundle update #{name}` #{versions} · #{advisory.fetch('url')}")
        end
      rescue JSON::ParserError, KeyError, TypeError, NoMethodError, SystemCallError
        scanner_failed
      end

      def scanner_failed
        add(category: 'deps', severity: 'error', location: 'Gemfile.lock',
            message: 'The dependency security check did not finish or returned an unreadable report.',
            suggestion: 'Run bundle-audit check --update and resolve any errors before publishing.')
      end

      def check_outdated_gems
        output, _, status = Open3.capture3('bundle', 'outdated', '--strict', '--parseable')
        unless status.success? || (status.exitstatus == 1 && output.include?('newest'))
          add(category: 'deps', severity: 'warn', location: 'Gemfile',
              message: 'Could not check for newer gems.', suggestion: 'Run bundle outdated --strict to check again.')
          return
        end

        output.each_line do |line|
          match = line.match(/(\S+)\s+\(newest\s+([^,\s)]+),\s+installed\s+([^,\s)]+)/)
          next unless match

          name, newest, installed = match.captures
          add(category: 'deps', severity: 'info', location: 'Gemfile',
              message: "#{name} is outdated (installed #{installed}, latest #{newest})",
              suggestion: "Run `bundle update #{name}` to address it")
        end
      end

      def cve_severity(criticality)
        case criticality
        when 'critical', 'high' then 'error'
        when 'medium'           then 'warn'
        else                         'info'
        end
      end

      # PATH walk instead of `system("command -v #{cmd} ...")` so the
      # caller can't inadvertently introduce shell injection. Callers
      # are hardcoded today, but the argv-free form is the safer default
      # and matches Search#command_available?.
      def command_available?(cmd)
        ENV['PATH'].to_s.split(File::PATH_SEPARATOR).any? do |dir|
          File.executable?(File.join(dir, cmd))
        end
      end
    end
  end
end
