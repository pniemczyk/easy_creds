# frozen_string_literal: true

require 'tty-spinner'

module EasyCreds
  module Actions
    module Status
      def self.call(ctx)
        env = ctx.env
        Theme.section("Status — #{env}")

        local_enc = ctx.io.enc_exists?(env)
        local_key = ctx.io.key_exists?(env)

        spinner = TTY::Spinner.new('[:spinner] Checking 1Password...', format: :dots)
        spinner.auto_spin
        remote_fields = ctx.op.item(env)
        key_stored    = ctx.op.read_credentials_key(env, ctx.config.credentials_item)
        spinner.stop('')

        puts ''
        print_local_status(env, local_enc, local_key)
        print_remote_status(ctx, env, remote_fields, key_stored)
        print_drift(ctx, env, local_enc, local_key, remote_fields)
        print_overlay_status(ctx, env)
      end

      private_class_method def self.print_local_status(env, local_enc, local_key)
        print_file_row("config/credentials/#{env}.yml.enc", local_enc)
        print_file_row("config/credentials/#{env}.key",     local_key)
      end

      private_class_method def self.print_remote_status(ctx, env, remote_fields, key_stored)
        vault = ctx.config.vault
        item_path = "op://#{vault}/#{env}"
        key_path  = "op://#{vault}/#{ctx.config.credentials_item}/#{env}"

        if remote_fields
          puts "  #{Theme.ok(Theme::ICONS[:ok])}  remote  #{item_path}  #{Theme.dim("(#{remote_fields.size} fields)")}"
        else
          puts "  #{Theme.warn(Theme::ICONS[:warn])}  remote  #{item_path}  #{Theme.dim('(not found)')}"
        end

        if key_stored
          puts "  #{Theme.ok(Theme::ICONS[:ok])}  key     #{key_path}  #{Theme.dim('(stored)')}"
        else
          puts "  #{Theme.warn(Theme::ICONS[:warn])}  key     #{key_path}  #{Theme.dim('(not stored)')}"
        end
      end

      private_class_method def self.print_drift(ctx, env, local_enc, local_key, remote_fields)
        puts ''
        unless local_enc && local_key && remote_fields
          Theme.notice('Cannot compare — missing local credentials or remote item')
          return
        end

        local_hash = ctx.io.read(env)
        changes    = Differ.compare(local: local_hash, remote: Flatten.unflatten(remote_fields))
        if changes.empty?
          Theme.success('in sync')
        else
          puts "  #{Theme.warn('drift:')} #{Theme.dim("(#{changes.size} change(s))")}"
          puts ''
          Views::DiffTable.render(changes)
        end
      end

      private_class_method def self.print_overlay_status(ctx, env)
        puts ''
        overlay = ctx.io.enc_exists?(env, local: true) && ctx.io.key_exists?(env, local: true)
        label   = overlay ? Theme.ok("present (#{env}_local.yml.enc)") : Theme.dim('absent')
        puts "  #{Theme.dim('local overlay:')} #{label}"
      end

      private_class_method def self.print_file_row(label, exists)
        icon = exists ? Theme.ok(Theme::ICONS[:ok]) : Theme.warn(Theme::ICONS[:warn])
        puts "  #{icon}  local   #{label}"
      end
    end
  end
end
