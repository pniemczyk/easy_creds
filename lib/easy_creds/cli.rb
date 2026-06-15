# frozen_string_literal: true

require 'tty-prompt'
require 'tty-screen'

module EasyCreds
  Context = Data.define(:env, :config, :op, :io, :theme, :prompt, :root)

  class CLI
    def self.start(project: nil, default_env: nil)
      root = project&.root || detect_root
      new(root: root, default_env: default_env).run
    rescue Interrupt
      puts "\n\n  #{Theme.dim('Bye!')}\n"
      exit 0
    end

    def initialize(root:, default_env: nil)
      @root        = Pathname.new(root)
      @default_env = default_env
      @config      = ConfigLoader.load(@root)
      @io          = CredentialsIO.new(@root)
      @prompt      = TTY::Prompt.new(interrupt: :exit, symbols: { selector: '›' })
    end

    def run
      check_op_cli!

      envs = EnvPicker.available(@root)
      abort 'No environments found in config/environments/.' if envs.empty?

      provider = build_op_client
      env      = pick_env(envs, provider)
      main_loop(env, provider, envs)
    end

    private

    def check_op_cli!
      return if system('which op > /dev/null 2>&1')

      abort "  #{Theme.error('op CLI not found.')} Install with: brew install 1password-cli"
    end

    def build_op_client
      vault = @config.vault || EasyCreds.config.default_vault || prompt_vault
      op = Providers::OnePassword.new(vault: vault, log_dir: @root.join('log'))
      until op.signed_in?
        puts "\n  #{Theme.warn('Not signed in to 1Password.')}"
        puts "  Run #{Theme.bold('op signin')} in another terminal, then press Enter..."
        $stdin.gets
      end
      op
    end

    def prompt_vault
      vaults = list_vaults
      if vaults.any?
        @prompt.select('Select vault:', vaults, cycle: true)
      else
        @prompt.ask('Enter vault name:')
      end
    end

    def list_vaults
      raw = `op vault list --format=json 2>/dev/null`
      return [] unless $CHILD_STATUS.success?

      JSON.parse(raw).map { |v| v['name'] }
    rescue JSON::ParserError
      []
    end

    def pick_env(envs, provider)
      # Skip the interactive picker when a valid env was passed on the command line.
      if @default_env && envs.include?(@default_env)
        Views::Header.render(build_context(env: @default_env, provider: provider))
        return @default_env
      end

      Views::Header.render(build_context(env: nil, provider: provider))
      @prompt.select(
        'Select environment:',
        envs,
        default: EnvPicker.default_index(envs, @config.default_env) + 1,
        cycle: true
      )
    end

    def main_loop(env, provider, envs)
      loop do
        ctx    = build_context(env: env, provider: provider)
        action = render_and_pick(ctx)

        case action
        when :status     then Actions::Status.call(ctx)
        when :push       then Actions::Push.call(ctx)
        when :pull       then Actions::Pull.call(ctx)
        when :init       then Actions::Init.call(ctx)
        when :edit       then Actions::Edit.call(ctx)
        when :editor_edit then Actions::EditorEdit.call(ctx)
        when :local then Actions::Local.call(ctx)
        when :switch
          envs = EnvPicker.available(@root)
          env  = @prompt.select('Select environment:', envs, cycle: true)
          next
        when :quit
          puts "\n  #{Theme.dim('Bye!')}\n"
          break
        end

        pause
      end
    end

    def render_and_pick(ctx)
      Views::Header.render(ctx)
      Views::Menu.ask(@prompt)
    end

    def pause
      puts ''
      @prompt.keypress("  #{Theme.dim('Press any key to continue...')}", keys: %i[return space])
    rescue StandardError
      nil
    end

    def build_context(env:, provider:)
      Context.new(
        env: env,
        config: @config,
        op: provider,
        io: @io,
        theme: Theme,
        prompt: @prompt,
        root: @root
      )
    end

    def self.detect_root
      dir = Pathname.new(Dir.pwd)
      dir = dir.parent until dir.root? || dir.join('config/application.rb').exist?
      dir.root? ? Pathname.new(Dir.pwd) : dir
    end
    private_class_method :detect_root
  end
end
