# frozen_string_literal: true

require 'thor'
require 'yaml'
require 'shellwords'
require 'tty-screen'

module EasyCreds
  class ThorCLI < Thor
    def self.exit_on_failure? = true

    # No-args invocation → styled welcome instead of plain Thor help.
    def self.start(given_args = ARGV, config = {})
      given_args.empty? ? new.send(:welcome) : super
    end

    desc 'sync [ENV]', 'Interactive TUI to sync credentials with 1Password'
    method_option :vault,        type: :string,  desc: 'Override vault name'
    method_option :'no-register', type: :boolean, default: false,
                                  desc: 'Skip the auto-register prompt for unregistered projects'
    def sync(env = nil)
      EasyCreds.load_global_config!
      EasyCreds.ensure_default_template!
      check_first_run!

      EasyCreds.configure { |c| c.default_vault = options[:vault] } if options[:vault]

      registry = Projects::Registry.load
      project  = EasyCreds::Project.detect(Dir.pwd)

      if (known = registry.find_by_path(project.root))
        registry.touch(known)
        return EasyCreds::CLI.start(project: project, default_env: env)
      end

      if looks_like_project?(project) && !skip_register?
        result = Onboarding::RegisterPrompt.run(
          prompt: build_prompt, project: project, registry: registry
        )
        return if result == :quit

        return EasyCreds::CLI.start(project: project, default_env: env)
      end

      outside_picker_loop(registry)
    end

    desc 'init', 'First-time gem setup (global config + vault selection)'
    method_option :'global-dir', type: :string, desc: 'Path to global easy_creds dir'
    def init
      EasyCreds.configure { |c| c.global_dir = options[:'global-dir'] } if options[:'global-dir']
      prompt = build_prompt
      EasyCreds::Onboarding::GemSetup.run(prompt: prompt)
    end

    desc 'onboard', 'Set up example.yml for the current project'
    method_option :template, type: :string, desc: 'Template name to use'
    method_option :force, type: :boolean, default: false, desc: 'Overwrite existing example.yml'
    def onboard
      EasyCreds.load_global_config!
      project = EasyCreds::Project.detect(Dir.pwd)
      EasyCreds::Onboarding::Runner.start(project: project, template: options[:template], force: options[:force])
    end

    desc 'doctor', 'Check gem health (op CLI, auth, project detection)'
    method_option :verbose, type: :boolean, default: false
    def doctor
      EasyCreds.load_global_config!
      ok = EasyCreds::Doctor.new(verbose: options[:verbose]).run
      exit 1 unless ok
    end

    desc 'install', 'Install overlay initializer into current Rails project'
    def install
      project = EasyCreds::Project.detect(Dir.pwd)
      unless project.is_a?(EasyCreds::Project::Rails)
        puts EasyCreds::Theme.warn('Not a Rails project — nothing to install.')
        exit 3
      end
      EasyCreds::Installer.new(project.root).run
    end

    desc 'projects', 'Browse and manage registered projects'
    def projects
      EasyCreds.load_global_config!
      registry = Projects::Registry.load
      outside_picker_loop(registry)
    end

    desc 'templates', 'Browse and manage global template library'
    def templates
      EasyCreds.load_global_config!
      Views::TemplatesMenu.run(build_prompt)
    end

    desc 'settings', 'Edit global easy_creds settings'
    def settings
      EasyCreds.load_global_config!
      Views::SettingsMenu.run(build_prompt)
    end

    desc 'tree', 'Print a tree of all available commands'
    def tree
      render_command_tree
    end

    desc 'version', 'Print easy_creds version'
    def version
      beastmode_version
    end

    private

    COMMAND_GROUPS = {
      'Setup'   => %w[init onboard install doctor],
      'Sync'    => %w[sync],
      'Manage'  => %w[projects templates settings],
      'Utility' => %w[tree version help]
    }.freeze
    private_constant :COMMAND_GROUPS

    def welcome
      EasyCreds.load_global_config!
      width = [TTY::Screen.width, 100].min
      inner = width - 4

      # ASCII art banner in rounded box
      art_lines = Theme::BANNER_ART.map { |l| "  #{Theme.accent(l)}" }
      vault      = EasyCreds.config.default_vault
      art_lines << ''
      art_lines << "  #{Theme.dim("v#{EasyCreds::VERSION}  ·  credentials ↔ 1Password sync  ·  vault: #{vault || '(not set)'}")}"
      rows = art_lines.map { |l| "#{Theme.box_side} #{Theme.rpad(l, inner)} #{Theme.box_side}" }
      puts ''
      puts Theme.box_top(width)
      puts rows
      puts Theme.box_bottom(width)
      puts ''
      puts "  #{Theme.tprompt_line}"
      puts ''

      registry = Projects::Registry.load
      if registry.projects.any?
        puts "  #{Theme.bold('Recent projects:')}"
        puts ''
        registry.projects
                .sort_by { |pr| -(pr.last_seen_at&.to_i || 0) }
                .first(3)
                .each do |pr|
          seen = Views::ProjectPicker.relative_time(pr.last_seen_at)
          kind = pr.rails? ? Theme.ok('[rails]') : Theme.accent('[std]')
          puts "  #{Theme.accent('›')} #{Theme.bold(pr.name.ljust(22))} #{kind}  #{Theme.dim(pr.display_path)}  #{Theme.dim(seen)}"
        end
        puts ''
      elsif first_run?
        puts "  #{Theme.warn('→ First time?')}  Run #{Theme.accent(Theme.bold('easy_creds init'))} to get started."
        puts ''
      end

      puts "  #{Theme.bold('Commands:')}"
      puts ''
      cmds  = self.class.commands
      max_w = cmds.keys.map(&:length).max || 0
      cmds.sort.each do |name, cmd|
        puts "  easy_creds #{Theme.accent(Theme.bold(name.ljust(max_w + 1)))}  #{Theme.dim('# ' + cmd.description)}"
      end
      puts ''
      puts "  #{Theme.dim('Run')} #{Theme.bold('easy_creds help [COMMAND]')} #{Theme.dim('for details.')}"
      puts ''
    end

    def outside_picker_loop(registry)
      prompt = build_prompt
      loop do
        system('clear')
        choice = Views::WelcomeScreen.run(registry)

        case choice
        when :quit then break
        when :templates
          system('clear')
          Views::TemplatesMenu.run(prompt)
        when :settings
          system('clear')
          Views::SettingsMenu.run(prompt)
        when :init_here
          system('clear')
          init_here(prompt, registry) and break
        when EasyCreds::Projects::Project
          handle_project_pick(choice, registry)
          break
        end
      end
    end

    def handle_project_pick(project, registry)
      unless project.exists_on_disk?
        prompt = build_prompt
        if prompt.yes?("Path #{project.path} no longer exists. Remove from registry?", default: true)
          registry.remove(project)
        end
        return
      end

      registry.touch(project)
      Dir.chdir(project.path) do
        detected = EasyCreds::Project.detect(project.path)
        EasyCreds::CLI.start(project: detected, default_env: nil)
      end
    end

    def init_here(prompt, registry)
      project = EasyCreds::Project.detect(Dir.pwd)
      result  = Onboarding::RegisterPrompt.run(prompt: prompt, project: project, registry: registry)
      return false if result == :quit

      EasyCreds::CLI.start(project: project, default_env: nil)
      true
    end

    def render_command_tree
      p = Theme.pastel
      puts ''
      puts "  #{Theme.header('easy_creds')}  #{Theme.dim('v' + EasyCreds::VERSION)}"
      puts "  #{Theme.dim('─' * 50)}"
      puts ''

      rendered = []
      COMMAND_GROUPS.each do |group_name, cmd_names|
        available = cmd_names.select { |n| self.class.commands.key?(n) }
        next if available.empty?

        puts "  #{Theme.bold(group_name)}"
        available.each_with_index do |name, i|
          cmd       = self.class.commands[name]
          connector = i == available.size - 1 ? '└─' : '├─'
          puts "  #{Theme.dim(connector)} #{Theme.accent(name.ljust(12))}  #{Theme.dim(cmd.description)}"
          rendered << name
        end
        puts ''
      end

      remaining = self.class.commands.keys.sort - rendered
      if remaining.any?
        puts "  #{Theme.bold('Other')}"
        remaining.each_with_index do |name, i|
          cmd       = self.class.commands[name]
          connector = i == remaining.size - 1 ? '└─' : '├─'
          puts "  #{Theme.dim(connector)} #{Theme.accent(name.ljust(12))}  #{Theme.dim(cmd.description)}"
        end
        puts ''
      end
    end

    def beastmode_version
      width  = 48
      inner  = width - 4

      lines = [
        "  #{Theme.header("#{Theme::ICONS[:lock]}  easy_creds")}  #{Theme.dim("v#{EasyCreds::VERSION}")}",
        '',
        "  #{Theme.dim("Ruby #{RUBY_VERSION} · #{RUBY_PLATFORM}")}"
      ]

      rows = lines.map { |l| "#{Theme.box_side} #{Theme.rpad(l, inner)} #{Theme.box_side}" }
      box  = ([Theme.box_top(width)] + rows + [Theme.box_bottom(width)]).join("\n")

      puts ''
      puts box.split("\n").map { |l| "  #{l}" }.join("\n")
      puts ''
      puts "  #{Theme.accent(Theme.bold('B E A S T M O D E'))}  #{Theme.dim('activated ⚡')}"
      puts ''
    end

    def check_first_run!
      return unless first_run?

      puts ''
      puts "  #{Theme.warn("#{Theme::ICONS[:warn]} First run detected!")}  #{Theme.dim('Setting up easy_creds...')}"
      puts ''
      EasyCreds::Onboarding::GemSetup.run(prompt: build_prompt)
    end

    def first_run?
      !File.exist?(File.join(EasyCreds.config.global_dir, 'config.yml'))
    end

    def looks_like_project?(project)
      project.rails? || File.directory?(File.join(project.root.to_s, '.git'))
    end

    def skip_register?
      options[:'no-register'] || ENV['EASY_CREDS_NO_REGISTER']
    end

    def build_prompt
      TTY::Prompt.new(interrupt: :exit, symbols: { selector: '›' })
    end
  end
end
