# frozen_string_literal: true

module EasyCreds
  module Onboarding
    class Runner
      def self.start(project: nil, **)
        prompt     = TTY::Prompt.new(interrupt: :exit)
        config_path = File.join(EasyCreds.config.global_dir, 'config.yml')

        GemSetup.run(prompt: prompt) unless File.exist?(config_path)

        root = project&.root || Dir.pwd
        ProjectWizard.run(prompt: prompt, root: root, **)
      end
    end
  end
end
