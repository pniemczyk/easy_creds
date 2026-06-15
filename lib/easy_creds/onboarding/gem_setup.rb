# frozen_string_literal: true

module EasyCreds
  module Onboarding
    class GemSetup
      GLOBAL_DIRS = %w[log templates projects].freeze

      def self.run(prompt:)
        new(prompt: prompt).run
      end

      def initialize(prompt:)
        @prompt = prompt
      end

      def run
        Theme.section('easy_creds — first time setup')

        global_dir = ask_global_dir
        EasyCreds.configure { |c| c.global_dir = global_dir }
        create_dirs(global_dir)
        seed_default_template(global_dir)
        seed_projects_registry(global_dir)
        check_op_cli!
        ensure_signed_in
        vault = pick_vault
        EasyCreds.configure { |c| c.default_vault = vault }
        write_config(global_dir)

        Theme.success("Setup complete. Config written to #{global_dir}/config.yml")
        Theme.notice('Run `easy_creds onboard` inside a project to scaffold credentials.')
        global_dir
      end

      private

      def ask_global_dir
        default = File.expand_path('~/.easy_creds')
        raw = @prompt.ask('Global config directory:', default: default)
        File.expand_path(raw)
      end

      def create_dirs(global_dir)
        GLOBAL_DIRS.each { |sub| FileUtils.mkdir_p(File.join(global_dir, sub)) }
        Theme.notice("Created #{global_dir}/")
      end

      def seed_default_template(global_dir)
        dest = File.join(global_dir, 'templates', 'default.yml')
        return if File.exist?(dest)

        src = File.join(Templates::Registry::BUNDLED_DIR, 'default-beastmode.yml')
        return unless File.exist?(src)

        FileUtils.cp(src, dest)
        Theme.notice("Seeded default template at #{dest}")
      end

      def seed_projects_registry(global_dir)
        projects_path = File.join(global_dir, 'projects.yml')
        return if File.exist?(projects_path)

        data = { 'schema_version' => 1, 'projects' => [] }
        File.write(projects_path, data.to_yaml)
        FileUtils.chmod(0o600, projects_path)
      end

      def check_op_cli!
        return if system('which op > /dev/null 2>&1')

        Theme.failure('op CLI not found. Install with: brew install 1password-cli')
        exit 2
      end

      def ensure_signed_in
        return if op_signed_in?

        Theme.notice('Not signed in to 1Password.')
        puts "  Run #{Theme.bold('op signin')} in another terminal, then press Enter..."
        $stdin.gets
        ensure_signed_in
      end

      def op_signed_in?
        system('op whoami > /dev/null 2>&1')
      end

      def pick_vault
        VaultPicker.pick(@prompt)
      end

      def write_config(global_dir)
        config_path = File.join(global_dir, 'config.yml')
        Configuration.write_file!(EasyCreds.config, config_path)
      end
    end
  end
end
