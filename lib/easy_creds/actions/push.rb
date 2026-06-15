# frozen_string_literal: true

require 'tty-spinner'

module EasyCreds
  module Actions
    module Push
      def self.call(ctx)
        env = ctx.env
        Theme.section("Push — local → op://#{ctx.config.vault}/#{env}")

        unless ctx.io.key_exists?(env)
          return Theme.failure("No local key (config/credentials/#{env}.key). Run `init` or `pull` first.")
        end
        unless ctx.io.enc_exists?(env)
          return Theme.failure("No local credentials (config/credentials/#{env}.yml.enc). Run `init` first.")
        end

        local_flat = Flatten.dot(ctx.io.read(env)).except(*ctx.config.ignore_keys)
        vault_ok, item_ok = check_remote(ctx, env)

        ensure_vault(ctx) unless vault_ok
        item_ok ? update_existing(ctx, env, local_flat) : create_new(ctx, env, local_flat)
        push_key_if_needed(ctx, env)
      end

      private_class_method def self.check_remote(ctx, env)
        spinner = TTY::Spinner.new('[:spinner] Connecting to 1Password...', format: :dots)
        spinner.auto_spin
        vault_ok = ctx.op.vault_exists?
        item_ok  = vault_ok && ctx.op.item_exists?(env)
        spinner.stop('')
        [vault_ok, item_ok]
      end

      private_class_method def self.ensure_vault(ctx)
        return unless ctx.prompt.yes?("Vault #{Theme.bold(ctx.config.vault)} does not exist. Create it?")

        spinner = TTY::Spinner.new('[:spinner] Creating vault...', format: :dots)
        spinner.auto_spin
        ctx.op.create_vault(ctx.config.vault)
        spinner.stop('')
        Theme.success('Vault created')
      end

      private_class_method def self.create_new(ctx, env, local_flat)
        count = local_flat.size
        return unless ctx.prompt.yes?("Item #{Theme.bold(env)} does not exist. Create with #{count} field(s)?")

        spinner = TTY::Spinner.new('[:spinner] Creating item...', format: :dots)
        spinner.auto_spin
        ok = ctx.op.create_item(env, local_flat)
        spinner.stop('')
        ok ? Theme.success('Item created') : Theme.failure('Failed to create item.')
      end

      private_class_method def self.update_existing(ctx, env, local_flat)
        remote_fields = ctx.op.item(env)
        remote_hash   = Flatten.unflatten(remote_fields || {})
        changes       = Differ.compare(local: Flatten.unflatten(local_flat), remote: remote_hash)

        puts ''
        if changes.empty?
          Theme.success('Already in sync — nothing to push')
          return
        end

        puts '  Changes to push:'
        Views::DiffTable.render(changes)
        puts ''
        apply_push(ctx, env, local_flat, remote_fields || {}, changes)
      end

      private_class_method def self.apply_push(ctx, env, local_flat, remote_fields, changes)
        action = ctx.prompt.select('Apply changes?', push_choices, cycle: false)
        case action
        when :apply
          perform_update(ctx, env, remote_fields.merge(local_flat), 'Pushing...')
        when :review
          resolved = review_changes(ctx, changes, local_flat, remote_fields)
          perform_update(ctx, env, resolved, 'Pushing resolved fields...')
        when :cancel
          Theme.notice('Push cancelled')
        end
      end

      private_class_method def self.push_choices
        [
          { name: 'apply  — push all changes',   value: :apply },
          { name: 'review — resolve key by key', value: :review },
          { name: 'cancel',                      value: :cancel }
        ]
      end

      private_class_method def self.perform_update(ctx, env, all_fields, msg)
        spinner = TTY::Spinner.new("[:spinner] #{msg}", format: :dots)
        spinner.auto_spin
        ok = ctx.op.update_item(env, all_fields)
        spinner.stop('')
        ok ? Theme.success("Pushed #{all_fields.size} field(s)") : Theme.failure('Push failed.')
      end

      private_class_method def self.push_key_if_needed(ctx, env)
        return unless ctx.io.key_exists?(env)

        local_key  = ctx.io.key_value(env)
        stored_key = ctx.op.read_credentials_key(env, ctx.config.credentials_item)
        return Theme.notice('Encryption key already in sync') if stored_key == local_key

        store_key(ctx, env, local_key, stored_key)
      end

      private_class_method def self.store_key(ctx, env, local_key, stored_key)
        label     = stored_key ? 'Update' : 'Store'
        cred_path = "op://#{ctx.config.vault}/#{ctx.config.credentials_item}/#{env}"
        return unless ctx.prompt.yes?("#{label} encryption key in #{cred_path}?")

        spinner = TTY::Spinner.new('[:spinner] Storing key...', format: :dots)
        spinner.auto_spin
        ok = ctx.op.write_credentials_key(env, local_key, ctx.config.credentials_item)
        spinner.stop('')
        ok ? Theme.success('Key stored') : Theme.failure('Key store failed')
      end

      private_class_method def self.review_changes(ctx, changes, local_flat, remote_fields)
        resolved = remote_fields.dup
        changes.each do |change|
          action = prompt_change(ctx, change, local_flat, remote_fields)
          resolved[change.key] = local_flat[change.key] if action == :local
          resolved[change.key] = ctx.prompt.ask('New value (input hidden):') { |q| q.echo(false) } if action == :enter
        end
        resolved
      end

      private_class_method def self.prompt_change(ctx, change, local_flat, remote_fields)
        puts ''
        puts "  #{Theme.bold(change.key)}  #{Theme.dim("(#{change.kind})")}"
        puts "  #{Theme.dim('local: ')} #{local_flat[change.key] ? '(set)' : '(missing)'}"
        puts "  #{Theme.dim('remote:')} #{remote_fields[change.key] ? '(set)' : '(missing)'}"
        ctx.prompt.select("Action for #{Theme.key_tag(change.key)}:", [
                            { name: 'use local  value', value: :local },
                            { name: 'use remote value', value: :remote },
                            { name: 'enter new  value', value: :enter },
                            { name: 'skip (keep as-is)', value: :skip }
                          ], cycle: false)
      end
    end
  end
end
