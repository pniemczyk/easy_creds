# frozen_string_literal: true

module EasyCreds
  module Views
    module Header
      def self.render(ctx)
        system('clear') || system('cls')
        puts Theme.banner(ctx.config.vault, EnvPicker.available(ctx.root))
        puts ''
        puts "  #{Theme.tprompt_line}"
        puts ''
        puts sign_in_line(ctx.op&.account_email)
        puts env_vault_line(ctx)
        puts project_line(ctx.root)
        puts ''
      end

      private_class_method def self.sign_in_line(email)
        if email
          "  #{Theme.ok(Theme::ICONS[:ok])}  signed in to 1Password  #{Theme.dim("(#{email})")}"
        else
          "  #{Theme.error(Theme::ICONS[:error])}  not signed in to 1Password"
        end
      end

      private_class_method def self.env_vault_line(ctx)
        env_label   = ctx.env   ? Theme.env_tag(ctx.env)                : Theme.dim('none selected')
        vault_label = ctx.config.vault ? Theme.bold(ctx.config.vault) : Theme.dim('(not set)')
        "  #{Theme.dim('env')}      #{env_label}   #{Theme.dim('vault')} #{vault_label}"
      end

      private_class_method def self.project_line(root)
        project = Project.detect(root)
        kind    = project.rails? ? Theme.ok('Rails') : Theme.accent('Standalone')
        path    = Theme.dim(root.to_s.gsub(Dir.home, '~'))
        "  #{Theme.dim('project')}  #{kind}  #{path}"
      end
    end
  end
end
