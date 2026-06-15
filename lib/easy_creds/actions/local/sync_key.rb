# frozen_string_literal: true

require 'tty-spinner'

module EasyCreds
  module Actions
    module Local
      module SyncKey
        def self.call(ctx)
          Theme.section("Local overlay — sync key #{ctx.env}_local")

          direction = ctx.prompt.select(
            'Sync direction:',
            [
              { name: "push  — upload #{ctx.env}_local.key to 1Password", value: :push },
              { name: 'pull  — download key from 1Password', value: :pull },
              { name: 'cancel', value: :cancel }
            ],
            cycle: false
          )

          return if direction == :cancel

          local_field = "#{ctx.env}_local"
          direction == :push ? push_key(ctx, local_field) : pull_key(ctx, local_field)
        end

        private_class_method def self.push_key(ctx, local_field)
          unless ctx.io.key_exists?(ctx.env, local: true)
            Theme.failure("#{ctx.env}_local.key not found locally. Run `init` first.")
            return
          end

          key_val = ctx.io.key_value(ctx.env, local: true)
          spinner = TTY::Spinner.new('[:spinner] Pushing key to 1Password...', format: :dots)
          spinner.auto_spin
          ok = ctx.op.write_credentials_key(local_field, key_val, ctx.config.credentials_item)
          spinner.stop('')
          if ok
            Theme.success("Key pushed to op://#{ctx.config.vault}/#{ctx.config.credentials_item}/#{local_field}")
          else
            Theme.failure('Failed to push key — check op CLI logs')
          end
        end

        private_class_method def self.pull_key(ctx, local_field)
          spinner = TTY::Spinner.new('[:spinner] Pulling key from 1Password...', format: :dots)
          spinner.auto_spin
          remote_key = ctx.op.read_credentials_key(local_field, ctx.config.credentials_item)
          spinner.stop('')

          unless remote_key
            Theme.failure("Key not found at op://#{ctx.config.vault}/#{ctx.config.credentials_item}/#{local_field}")
            return
          end

          ctx.io.write_key(ctx.env, remote_key, local: true)
          Theme.success("Key pulled to config/credentials/#{ctx.env}_local.key")
        end
      end
    end
  end
end
