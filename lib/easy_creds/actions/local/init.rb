# frozen_string_literal: true

module EasyCreds
  module Actions
    module Local
      module Init
        def self.call(ctx)
          Theme.section("Local overlay — init #{ctx.env}_local")

          if ctx.io.enc_exists?(ctx.env, local: true)
            Theme.notice("#{ctx.env}_local.yml.enc already exists. Use `edit` or `editor-edit` to modify it.")
            return
          end

          create_overlay!(ctx)
        end

        private_class_method def self.create_overlay!(ctx)
          ctx.io.add_local_gitignore_rule!
          ctx.io.ensure_key!(ctx.env, local: true)
          ctx.io.write(ctx.env, {}, local: true)

          puts ''
          Theme.success("Created config/credentials/#{ctx.env}_local.yml.enc")
          Theme.success("Created config/credentials/#{ctx.env}_local.key")

          Local::EditorEdit.call(ctx) if ctx.prompt.yes?('Open in editor now?')
        end
      end
    end
  end
end
