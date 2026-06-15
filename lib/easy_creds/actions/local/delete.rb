# frozen_string_literal: true

require 'pathname'

module EasyCreds
  module Actions
    module Local
      module Delete
        def self.call(ctx)
          env = ctx.env
          Theme.section("Local overlay — delete #{env}_local")

          enc_exists = ctx.io.enc_exists?(env, local: true)
          key_exists = ctx.io.key_exists?(env, local: true)

          return Theme.notice("No local overlay files found for #{env}.") unless enc_exists || key_exists

          preview_files(env, enc_exists, key_exists)
          return Theme.notice('Cancelled') unless ctx.prompt.yes?('Are you sure?', default: false)

          perform_delete(Pathname.new(ctx.root), env, enc_exists, key_exists)
        end

        private_class_method def self.preview_files(env, enc_exists, key_exists)
          puts ''
          puts '  This will permanently delete:'
          puts "  #{Theme.warn("config/credentials/#{env}_local.yml.enc")}" if enc_exists
          puts "  #{Theme.warn("config/credentials/#{env}_local.key")}"     if key_exists
          puts ''
        end

        private_class_method def self.perform_delete(root, env, enc_exists, key_exists)
          delete_file(root.join("config/credentials/#{env}_local.yml.enc"), "#{env}_local.yml.enc") if enc_exists
          delete_file(root.join("config/credentials/#{env}_local.key"),     "#{env}_local.key")     if key_exists
        end

        private_class_method def self.delete_file(path, label)
          path.delete
          Theme.success("Deleted #{label}")
        end
      end
    end
  end
end
