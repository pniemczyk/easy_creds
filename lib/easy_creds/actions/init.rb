# frozen_string_literal: true

require 'tty-spinner'

module EasyCreds
  module Actions
    module Init
      def self.call(ctx)
        Theme.section("Init — bootstrap credentials/#{ctx.env}.yml.enc")
        return unless overwrite?(ctx)

        template = load_template(ctx)
        return unless template

        remote_fields = fetch_remote(ctx)
        state = build_state(template, remote_fields, ctx.config.ignore_keys)
        run_navigator(state, ctx)
      end

      private_class_method def self.overwrite?(ctx)
        return true unless ctx.io.enc_exists?(ctx.env)

        Theme.warning("config/credentials/#{ctx.env}.yml.enc already exists.")
        ctx.prompt.yes?('Continue and overwrite with a new file?', default: false)
      end

      private_class_method def self.load_template(ctx)
        tpl = ctx.io.example_template
        return tpl unless tpl.empty?

        Theme.failure('config/credentials/example.yml not found. Cannot bootstrap.')
        nil
      end

      private_class_method def self.fetch_remote(ctx)
        spinner = TTY::Spinner.new('[:spinner] Checking 1Password for existing values...', format: :dots)
        spinner.auto_spin
        fields = Flatten.dot(ctx.op.item(ctx.env) || {})
        spinner.stop('')
        fields
      end

      private_class_method def self.run_navigator(state, ctx)
        puts ''
        Theme.notice("Opening navigator — #{state.total} keys from example.yml")
        puts ''
        sleep 0.8

        result = Views::InitTree.run(state, ctx)
        result == :saved ? save!(state, ctx) : Theme.warning('Init aborted — no files written.')
      end

      private_class_method def self.build_state(template, remote_fields, ignore_keys)
        entries = Flatten.dot(template).filter_map do |key, placeholder|
          next if ignore_keys.include?(key)

          Entry.new(
            key: key,
            placeholder: placeholder,
            hint: Generators.hint_for(key),
            op_value: remote_fields[key]
          )
        end
        InitState.new(entries: entries, op_values: remote_fields)
      end

      private_class_method def self.save!(state, ctx)
        env         = ctx.env
        result_flat = state.entries.reject { |e| e.source == :unset }.to_h { |e| [e.key, e.value] }

        ctx.io.ensure_key!(env) unless ctx.io.key_exists?(env)
        ensure_gitignore(ctx)

        ctx.io.write(env, Flatten.unflatten(result_flat))
        Theme.success("Wrote config/credentials/#{env}.yml.enc (#{result_flat.size} keys)")

        offer_push(ctx, env)
      end

      private_class_method def self.ensure_gitignore(ctx)
        return if ctx.io.gitignore_has_rule?

        ctx.io.add_gitignore_rule!
        Theme.notice('Added /config/credentials/*.key to .gitignore')
      end

      private_class_method def self.offer_push(ctx, env)
        puts ''
        Actions::Push.call(ctx) if ctx.prompt.yes?("Push these credentials to op://#{ctx.config.vault}/#{env} now?")
      end
    end
  end
end
