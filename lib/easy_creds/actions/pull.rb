# frozen_string_literal: true

require 'tty-spinner'

module EasyCreds
  module Actions
    module Pull
      def self.call(ctx)
        env = ctx.env
        Theme.section("Pull — op://#{ctx.config.vault}/#{env} → local")

        spinner = TTY::Spinner.new('[:spinner] Fetching from 1Password...', format: :dots)
        spinner.auto_spin
        remote_fields = ctx.op.item(env)
        stored_key    = ctx.op.read_credentials_key(env, ctx.config.credentials_item)
        spinner.stop('')

        unless remote_fields
          Theme.failure("No item found at op://#{ctx.config.vault}/#{env}. Run `push` or `init` first.")
          return
        end

        remote_hash = Flatten.unflatten(remote_fields)
        if ctx.io.enc_exists?(env)
          pull_with_diff(ctx, env, remote_hash, remote_fields, stored_key)
        else
          fresh_pull(ctx, env, remote_hash, remote_fields, stored_key)
        end

        offer_key_restore(ctx, env, stored_key)
      end

      private_class_method def self.fresh_pull(ctx, env, remote_hash, remote_fields, stored_key)
        count = remote_fields.size
        return unless ctx.prompt.yes?("No local credentials for #{env}. Create from remote (#{count} fields)?")

        ensure_key(ctx, env, stored_key)
        ctx.io.write(env, remote_hash)
        Theme.success("Created config/credentials/#{env}.yml.enc")
      end

      private_class_method def self.pull_with_diff(ctx, env, remote_hash, _remote_fields, stored_key)
        local_hash = ctx.io.read(env)
        changes    = Differ.compare(local: local_hash, remote: remote_hash)

        puts ''
        if changes.empty?
          Theme.success('Already in sync — nothing to pull')
          return
        end

        puts '  Changes from remote:'
        Views::DiffTable.render(changes)
        puts ''
        apply_pull(ctx, changes, local_hash, remote_hash, stored_key)
      end

      private_class_method def self.apply_pull(ctx, changes, local_hash, remote_hash, stored_key)
        env    = ctx.env
        action = ctx.prompt.select('Apply changes?', pull_choices, cycle: false)
        case action
        when :apply
          ensure_key(ctx, env, stored_key)
          ctx.io.write(env, remote_hash)
          Theme.success("Pulled #{Flatten.dot(remote_hash).size} field(s)")
        when :review
          resolved = review_changes(ctx, changes, local_hash, remote_hash)
          ensure_key(ctx, env, stored_key)
          ctx.io.write(env, resolved)
          Theme.success('Pulled resolved fields')
        when :cancel
          Theme.notice('Pull cancelled')
        end
      end

      private_class_method def self.pull_choices
        [
          { name: 'apply  — pull all changes',   value: :apply },
          { name: 'review — resolve key by key', value: :review },
          { name: 'cancel',                      value: :cancel }
        ]
      end

      private_class_method def self.ensure_key(ctx, env, stored_key)
        if stored_key && !ctx.io.key_exists?(env)
          ctx.io.write_key(env, stored_key)
          Theme.notice("Wrote config/credentials/#{env}.key from 1Password")
          ensure_gitignore(ctx)
        elsif !ctx.io.key_exists?(env)
          ctx.io.ensure_key!(env)
          Theme.notice("Generated new key at config/credentials/#{env}.key")
          ensure_gitignore(ctx)
        end
      end

      private_class_method def self.ensure_gitignore(ctx)
        return if ctx.io.gitignore_has_rule?

        ctx.io.add_gitignore_rule!
        Theme.notice('Added /config/credentials/*.key to .gitignore')
      end

      private_class_method def self.offer_key_restore(ctx, env, stored_key)
        return if ctx.io.key_exists?(env) || !stored_key

        puts ''
        Theme.notice('Encryption key found in 1Password but missing locally')
        return unless ctx.prompt.yes?("Restore config/credentials/#{env}.key from 1Password?")

        ctx.io.write_key(env, stored_key)
        Theme.success('Key restored')
        ensure_gitignore(ctx)
      end

      private_class_method def self.review_changes(ctx, changes, local_hash, remote_hash)
        local_flat  = Flatten.dot(local_hash)
        remote_flat = Flatten.dot(remote_hash)
        resolved    = local_flat.dup

        changes.each do |change|
          action = prompt_change(ctx, change, local_flat, remote_flat)
          resolved[change.key] = remote_flat[change.key] if action == :remote
          resolved.delete(change.key) if action == :remote && remote_flat[change.key].nil?
        end

        Flatten.unflatten(resolved)
      end

      private_class_method def self.prompt_change(ctx, change, local_flat, remote_flat)
        puts ''
        puts "  #{Theme.bold(change.key)}  #{Theme.dim("(#{change.kind})")}"
        puts "  #{Theme.dim('local: ')} #{local_flat[change.key]  ? '(set)' : '(missing)'}"
        puts "  #{Theme.dim('remote:')} #{remote_flat[change.key] ? '(set)' : '(missing)'}"
        ctx.prompt.select("Action for #{Theme.key_tag(change.key)}:", [
                            { name: 'use remote value', value: :remote },
                            { name: 'use local  value', value: :local },
                            { name: 'skip (keep local)', value: :skip }
                          ], cycle: false)
      end
    end
  end
end
