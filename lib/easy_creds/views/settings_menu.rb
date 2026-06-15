# frozen_string_literal: true

# rubocop:disable Metrics/MethodLength, Metrics/AbcSize

module EasyCreds
  module Views
    module SettingsMenu
      def self.run(prompt)
        loop do
          cfg = EasyCreds.config
          p   = Theme.pastel

          choice = prompt.select(
            "\nGlobal settings:",
            [
              { name: "  #{p.bold('default vault')}       #{p.dim('─')} #{cfg.default_vault || p.dim('(not set)')}",
                value: :vault },
              { name: "  #{p.bold('default template')}    #{p.dim('─')} #{cfg.default_template}",
                value: :template },
              { name: "  #{p.bold('default provider')}    #{p.dim('─')} #{cfg.default_provider}",
                value: :provider },
              { name: "  #{p.bold('editor')}              #{p.dim('─')} #{cfg.editor || p.dim('($VISUAL/$EDITOR)')}",
                value: :editor },
              { name: "  #{p.bold('test 1Password')}      #{p.dim('─')} verify op CLI sign-in",
                value: :op_test },
              { name: "  #{p.bold('show paths')}          #{p.dim('─')} display config / template / project locations",
                value: :paths },
              { name: "  #{p.bold('prune missing')}       #{p.dim('─')} remove registry entries for deleted paths",
                value: :prune },
              { name: "  #{p.dim('back')}", value: :back }
            ],
            cycle: true, per_page: 10
          )

          case choice
          when :back     then return
          when :vault    then update_setting(:default_vault,    prompt_vault(prompt))
          when :template then update_setting(:default_template, prompt_template(prompt))
          when :provider then update_setting(:default_provider,
                                            prompt.select('Provider:', [{ name: '1Password', value: :onepassword }]))
          when :editor   then update_setting(:editor,
                                            prompt.ask('Editor command:', default: cfg.editor))
          when :op_test  then run_op_test
          when :paths    then show_paths(cfg)
          when :prune    then prune_projects(prompt)
          end
        end
      end

      def self.update_setting(attr, value)
        return unless value

        EasyCreds.configure { |c| c.public_send(:"#{attr}=", value) }
        path = File.join(EasyCreds.config.global_dir, 'config.yml')
        Configuration.write_file!(EasyCreds.config, path)
        Theme.success("#{attr} → #{value}")
      end

      def self.prompt_vault(prompt)
        VaultPicker.pick(prompt)
      end

      def self.prompt_template(prompt)
        registry = Templates::Registry.new(global_dir: EasyCreds.config.global_dir)
        names    = registry.list.map(&:to_s)
        prompt.select('Select default template:', names, cycle: true)&.to_sym
      end

      def self.run_op_test
        if system('op whoami > /dev/null 2>&1')
          email = `op whoami --format=json 2>/dev/null`.then do |raw|
            JSON.parse(raw)['email']
          rescue StandardError
            '(unknown)'
          end
          Theme.success("Signed in to 1Password as #{email}")
        else
          Theme.failure('Not signed in to 1Password. Run: op signin')
        end
      end

      def self.show_paths(cfg)
        p = Theme.pastel
        puts ''
        puts "  #{p.dim('global dir')}      #{cfg.global_dir}"
        puts "  #{p.dim('config.yml')}      #{File.join(cfg.global_dir, 'config.yml')}"
        puts "  #{p.dim('templates')}       #{cfg.resolved_templates_dir}"
        puts "  #{p.dim('projects.yml')}    #{Projects::Registry.registry_path}"
        puts ''
        puts '  Press enter to continue...'
        $stdin.gets
      end

      def self.prune_projects(prompt)
        registry = Projects::Registry.load
        gone     = registry.prune_missing!

        if gone.empty?
          Theme.notice('No missing projects found.')
        else
          gone.each { |pr| Theme.success("Removed #{pr.name} (#{pr.path})") }
        end
      end
    end
  end
end

# rubocop:enable Metrics/MethodLength, Metrics/AbcSize
