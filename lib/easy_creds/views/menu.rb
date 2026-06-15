# frozen_string_literal: true

module EasyCreds
  module Views
    module Menu
      def self.ask(prompt)
        p = Theme.pastel

        choices = [
          # ── Inspect ───────────────────────────────────────────────────────
          { name: Theme.dim('  ── Inspect ──────────────────────────────────'),
            value: nil, disabled: '' },
          { name: "  #{Theme.bold('status')}    #{Theme.dim('─')} show local vs 1Password drift",
            value: :status },

          # ── Sync ──────────────────────────────────────────────────────────
          { name: Theme.dim('  ── Sync ─────────────────────────────────────'),
            value: nil, disabled: '' },
          { name: "  #{Theme.bold('init')}      #{Theme.dim('─')} bootstrap credentials from example.yml",
            value: :init },
          { name: "  #{Theme.bold('push')}      #{Theme.dim('─')} #{Theme::ICONS[:push]} local → 1Password",
            value: :push },
          { name: "  #{Theme.bold('pull')}      #{Theme.dim('─')} #{Theme::ICONS[:pull]} 1Password → local",
            value: :pull },

          # ── Edit ──────────────────────────────────────────────────────────
          { name: Theme.dim('  ── Edit ─────────────────────────────────────'),
            value: nil, disabled: '' },
          { name: "  #{Theme.bold('edit')}      #{Theme.dim('─')} interactive key-by-key editor",
            value: :edit },
          { name: "  #{Theme.bold('editor')}    #{Theme.dim('─')} open decrypted YAML in $EDITOR",
            value: :editor_edit },

          # ── Other ─────────────────────────────────────────────────────────
          { name: Theme.dim('  ─────────────────────────────────────────────'),
            value: nil, disabled: '' },
          { name: "  #{Theme.bold('local')}     #{Theme.dim('─')} manage encrypted local override",
            value: :local },
          { name: "  #{Theme.bold('switch')}    #{Theme.dim('─')} change environment",
            value: :switch },
          { name: "  #{Theme.dim('quit')}",
            value: :quit }
        ]

        prompt.select(
          "\nWhat would you like to do?",
          choices,
          cycle: true,
          filter: false,
          per_page: choices.size
        )
      end
    end
  end
end
