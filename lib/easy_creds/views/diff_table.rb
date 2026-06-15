# frozen_string_literal: true

require 'tty-table'

module EasyCreds
  module Views
    module DiffTable
      HEADER = %w[change key where].freeze

      CHANGE_LABELS = { added: 'remote-only', removed: 'local-only', modified: 'differs' }.freeze

      def self.render(changes)
        if changes.empty?
          puts Theme.ok('  (no changes — already in sync)')
          return
        end

        puts build_table(changes)
        puts Theme.dim("  #{changes.size} change(s) — values not shown")
      end

      private_class_method def self.build_table(changes)
        rows = changes.map { |c| change_row(c) }
        TTY::Table.new(HEADER, rows).render(:unicode, padding: [0, 1])
      end

      private_class_method def self.change_row(change)
        [
          "#{Theme.change_color(change.kind)} #{CHANGE_LABELS[change.kind]}",
          Theme.key_tag(change.key),
          Theme.dim(change.side.to_s)
        ]
      end
    end
  end
end
