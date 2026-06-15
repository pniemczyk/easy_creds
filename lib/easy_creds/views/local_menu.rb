# frozen_string_literal: true

module EasyCreds
  module Views
    module LocalMenu
      def self.ask(prompt, env)
        choices = [
          { name: "  #{Theme.bold('status')}      #{Theme.dim('─')} show local overlay file + key presence",
            value: :status },
          { name: "  #{Theme.bold('init')}        #{Theme.dim('─')} create #{env}_local.yml.enc + key",
            value: :init },
          { name: Theme.dim('  ─────────────────────────────────────────────'),
            value: nil, disabled: '' },
          { name: "  #{Theme.bold('edit')}        #{Theme.dim('─')} interactive key-by-key editor (local)",
            value: :edit },
          { name: "  #{Theme.bold('editor-edit')} #{Theme.dim('─')} open local YAML in $EDITOR",
            value: :editor_edit },
          { name: "  #{Theme.bold('sync-key')}    #{Theme.dim('─')} push/pull #{env}_local.key to 1Password",
            value: :sync_key },
          { name: Theme.dim('  ─────────────────────────────────────────────'),
            value: nil, disabled: '' },
          { name: "  #{Theme.dim("delete      ─ remove #{env}_local.yml.enc + .key")}",
            value: :delete },
          { name: "  #{Theme.dim('back        ─ return to main menu')}",
            value: :back }
        ]

        prompt.select(
          "\nLocal overlay — #{Theme.env_tag(env)}:",
          choices,
          cycle: true,
          filter: false,
          per_page: choices.size
        )
      end
    end
  end
end
