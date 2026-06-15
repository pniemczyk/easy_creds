# frozen_string_literal: true

module EasyCreds
  module Actions
    module Local
      module Status
        def self.call(ctx)
          env = ctx.env
          Theme.section("Local overlay — #{env}_local")

          enc_exists = ctx.io.enc_exists?(env, local: true)
          key_exists = ctx.io.key_exists?(env, local: true)
          gi_ok      = ctx.io.gitignore_has_local_rule?

          puts ''
          print_status_rows(env, enc_exists, key_exists, gi_ok)
          print_key_count(ctx) if enc_exists && key_exists
        end

        private_class_method def self.print_status_rows(env, enc_exists, key_exists, gi_ok)
          print_row("#{env}_local.yml.enc", enc_exists, presence(enc_exists))
          print_row("#{env}_local.key    ", key_exists, presence(key_exists))
          print_row('.gitignore rule     ', gi_ok, gi_label(gi_ok))
        end

        private_class_method def self.print_row(label, flag, value_str)
          icon = flag ? Theme.ok(Theme::ICONS[:ok]) : Theme.warn(Theme::ICONS[:warn])
          puts "  #{icon}  #{label}  #{value_str}"
        end

        private_class_method def self.presence(flag)
          flag ? Theme.ok('present') : Theme.dim('absent')
        end

        private_class_method def self.gi_label(flag)
          flag ? Theme.ok('present') : Theme.warn('missing — run init to add')
        end

        private_class_method def self.print_key_count(ctx)
          puts ''
          count = Flatten.dot(ctx.io.read(ctx.env, local: true)).size
          puts "  #{Theme.dim('keys in overlay:')} #{Theme.bold(count.to_s)}"
        rescue StandardError => e
          puts "  #{Theme.warn('Could not read overlay:')} #{e.message}"
        end
      end
    end
  end
end
