# frozen_string_literal: true

# rubocop:disable Naming/PredicateMethod

require 'tty-spinner'

module EasyCreds
  module Actions
    module Edit
      def self.call(ctx, local: false)
        label = local ? "#{ctx.env}_local" : ctx.env
        Theme.section("Edit — credentials/#{label}.yml.enc")

        unless ctx.io.key_exists?(ctx.env, local: local)
          Theme.failure('No local key. Run `init` or `pull` first.')
          return
        end

        local_hash, remote_fields = load_data(ctx, local: local)
        local_flat  = Flatten.dot(local_hash)
        modified    = run_edit_loop(ctx, local_flat, remote_fields, local: local)

        persist(ctx, local_flat, label, local: local, modified: modified)
      end

      private_class_method def self.run_edit_loop(ctx, local_flat, remote_flat, local:)
        modified = false
        loop do
          puts ''
          all_keys = (local_flat.keys | remote_flat.keys).sort
          choices  = all_keys.map do |k|
            { name: format_key_choice(k, local_flat, remote_flat, local: local), value: k }
          end
          choices << { name: Theme.dim('─── done ───'), value: :done }

          key = ctx.prompt.select('Pick a key to edit:', choices, cycle: true, filter: true, per_page: 15)
          break if key == :done

          modified = true if edit_key(ctx, key, local_flat, remote_flat, local: local)
        end
        modified
      end

      private_class_method def self.load_data(ctx, local:)
        if local
          spinner = TTY::Spinner.new('[:spinner] Reading...', format: :dots)
          spinner.auto_spin
          result = ctx.io.read(ctx.env, local: true)
          spinner.stop('')
          [result, {}]
        else
          spinner = TTY::Spinner.new('[:spinner] Fetching...', format: :dots)
          spinner.auto_spin
          result        = ctx.io.read(ctx.env)
          remote_fields = ctx.op.item(ctx.env) || {}
          spinner.stop('')
          [result, remote_fields]
        end
      end

      private_class_method def self.persist(ctx, local_flat, label, local:, modified:)
        unless modified
          Theme.notice('No changes made')
          return
        end

        ctx.io.write(ctx.env, Flatten.unflatten(local_flat), local: local)
        Theme.success("Saved config/credentials/#{label}.yml.enc")

        Actions::Push.call(ctx) if !local && ctx.prompt.yes?('Push changes to 1Password now?')
      end

      private_class_method def self.format_key_choice(key, local_flat, remote_flat, local: false)
        in_local  = local_flat.key?(key)
        in_remote = remote_flat.key?(key)
        hint      = Generators.hint_for(key)

        flags = []
        flags << Theme.ok('L') if in_local
        flags << Theme.dim('-') unless in_local
        unless local
          flags << Theme.info('R') if in_remote
          flags << Theme.dim('-') unless in_remote
        end
        flags << Theme.dim(' ⚡') if hint

        "#{Theme.key_tag(key.ljust(45))} #{flags.join}"
      end

      private_class_method def self.edit_key(ctx, key, local_flat, remote_flat, local: false)
        hint       = Generators.hint_for(key)
        local_val  = local_flat[key]
        remote_val = remote_flat[key]

        puts ''
        puts "  #{Theme.bold(key)}"
        puts "  #{Theme.dim('local: ')}  #{local_val  ? '(set)' : Theme.dim('(missing)')}"
        puts "  #{Theme.dim('remote:')}  #{remote_val ? '(set)' : Theme.dim('(missing)')}" unless local
        puts "  #{Theme.dim('generator:')} #{hint}" if hint

        action = ctx.prompt.select('Action:', build_choices(hint, remote_val, local_val, local: local), cycle: false)
        apply_edit(action, ctx, local_flat, key: key, remote_val: remote_val)
      end

      private_class_method def self.build_choices(hint, remote_val, local_val, local:)
        choices = []
        choices << { name: "generate  (#{hint})", value: :generate } if hint
        choices << { name: 'enter new value',      value: :enter }
        choices << { name: 'use remote value',     value: :use_remote } if remote_val && !local
        choices << { name: 'delete (remove key)',  value: :delete } if local_val
        choices << { name: 'cancel',               value: :cancel }
        choices
      end

      private_class_method def self.apply_edit(action, ctx, local_flat, key:, remote_val:)
        hint = Generators.hint_for(key)
        case action
        when :generate  then apply_generate(hint, key, local_flat, ctx)
        when :enter     then apply_enter(ctx, key, local_flat)
        when :use_remote
          local_flat[key] = remote_val
          puts "  #{Theme.ok('Copied from remote')}"
          true
        when :delete
          local_flat.delete(key)
          puts "  #{Theme.warn('Deleted')}"
          true
        when :cancel then false
        end
      end

      private_class_method def self.apply_generate(hint, key, local_flat, ctx)
        val = Generators.generate(hint, root: ctx.root)
        if val.is_a?(Hash)
          val.each { |k, v| local_flat[k] = v }
          puts "  #{Theme.ok("Generated #{val.size} key(s)")}"
        else
          local_flat[key] = val
          puts "  #{Theme.ok('Generated')}"
        end
        true
      end

      private_class_method def self.apply_enter(ctx, key, local_flat)
        val = ctx.prompt.ask('  Value (input hidden):') { |q| q.echo(false) }
        return false if val.blank?

        local_flat[key] = val
        puts "  #{Theme.ok('Set')}"
        true
      end
    end
  end
end

# rubocop:enable Naming/PredicateMethod
