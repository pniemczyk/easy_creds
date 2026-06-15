# frozen_string_literal: true

module EasyCreds
  module Onboarding
    module RegisterPrompt
      # Returns :registered, :continue, or :quit
      def self.run(prompt:, project:, registry:)
        return :continue if registry.find_by_path(project.root)

        Theme.section("New project detected at #{project.root}")
        choice = prompt.select(
          'Register this project with easy_creds?',
          [
            { name: 'register and continue', value: :register },
            { name: 'continue without registering', value: :skip },
            { name: 'quit', value: :quit }
          ],
          cycle: true
        )

        case choice
        when :register
          registry.register(
            name:       project_name(project),
            path:       project.root.to_s,
            kind:       project.rails? ? :rails : :standalone,
            github_url: detect_github_url(project.root)
          )
          :registered
        when :skip then :continue
        else            :quit
        end
      end

      def self.project_name(project)
        File.basename(project.root.to_s)
      end

      def self.detect_github_url(root)
        url = `git -C #{Shellwords.escape(root.to_s)} remote get-url origin 2>/dev/null`.strip
        url.empty? ? nil : url
      rescue StandardError
        nil
      end
    end
  end
end
