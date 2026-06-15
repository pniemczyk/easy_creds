# frozen_string_literal: true

require 'tempfile'
require 'shellwords'
require 'yaml'

module EasyCreds
  module Actions
    module EditorEdit
      def self.call(ctx, local: false)
        label = local ? "#{ctx.env}_local" : ctx.env
        Theme.section("Editor — credentials/#{label}.yml.enc")

        unless ctx.io.key_exists?(ctx.env, local: local)
          Theme.failure('No local key. Run `init` or `pull` first.')
          return
        end

        editor_cmd = resolve_editor
        unless editor_cmd
          Theme.failure("$VISUAL / $EDITOR is not set.\n  Examples: export EDITOR=\"code --wait\"")
          return
        end

        yaml_str = ctx.io.read_raw(ctx.env, local: local)
        saved    = edit_in_editor(ctx, label, yaml_str, editor_cmd, local: local)
        Actions::Push.call(ctx) if !local && saved && ctx.prompt.yes?('Push changes to 1Password now?')
      end

      private_class_method def self.edit_in_editor(ctx, label, yaml_str, editor_cmd, local:)
        saved = false
        Tempfile.create(["credentials_#{label}_", '.yml']) do |f|
          f.write(yaml_str)
          f.flush
          File.chmod(0o600, f.path)
          puts "  #{Theme.dim("#{editor_cmd.first} #{f.path}")}"
          puts "  #{Theme.dim('(save and close the file to continue)')}"
          puts ''
          system(*editor_cmd, f.path)
          saved = apply_edit(ctx, f.path, yaml_str, label, local: local)
        end
        saved
      end

      private_class_method def self.apply_edit(ctx, path, original, label, local:)
        new_yaml = File.read(path)
        begin
          YAML.safe_load(new_yaml, permitted_classes: [Symbol, Date, Time])
        rescue Psych::SyntaxError => e
          Theme.failure("YAML syntax error — not saved: #{e.message}")
          return false
        end
        return Theme.notice('No changes made') || false if new_yaml == original

        ctx.io.write_raw(ctx.env, new_yaml, local: local)
        Theme.success("Saved config/credentials/#{label}.yml.enc")
        true
      end

      private_class_method def self.resolve_editor
        raw = ENV['VISUAL'].presence || ENV['EDITOR'].presence
        return nil unless raw

        Shellwords.split(raw)
      rescue ArgumentError
        [raw]
      end
    end
  end
end
