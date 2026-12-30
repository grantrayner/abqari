# frozen_string_literal: true

module Abqari
  module CLI
    class Notify
      def self.run(argv)
        unless argv == ['--published']
          puts 'After the production site is live, run bundle exec abqari notify --published from its project folder.'
          return %w[-h --help].include?(argv.first)
        end

        previous = ENV['ABQARI_ENV']
        begin
          ENV['ABQARI_ENV'] = 'production'
          Site.new.notify_published!
          true
        ensure
          ENV['ABQARI_ENV'] = previous
        end
      end
    end
  end
end
