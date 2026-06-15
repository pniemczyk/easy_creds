# frozen_string_literal: true

module EasyCreds
  module Views
    # Pure keystroke → state mutation dispatcher.
    # Returns nil (normal redraw), or a signal symbol:
    #   :manual_entry  — caller must prompt for hidden input
    #   :save          — caller should write the file and exit
    #   :quit          — caller should confirm and exit
    #   :toggle_help   — caller flips the help overlay flag
    module InitDispatch
      UP        = ["\e[A", 'k'].freeze
      DOWN      = ["\e[B", 'j'].freeze
      PAGE_UP   = ["\e[5~", "\e[I"].freeze
      PAGE_DOWN = ["\e[6~", "\e[G"].freeze
      HOME_KEY  = ["\e[H", "\e[1~", "\eOH"].freeze
      END_KEY   = ["\e[F", "\e[4~", "\eOF"].freeze

      # Keys that return a signal directly without touching state.
      SIGNAL_KEYS = {
        'm' => :manual_entry,
        's' => :save, 'S' => :save,
        'q' => :quit, "\e" => :quit,
        '?' => :toggle_help, 'h' => :toggle_help
      }.freeze

      # Returns nil (redraw) or a signal symbol (:manual_entry, :save, :quit, :toggle_help).
      def self.handle(key, state, root: nil)
        nav = navigate(key, state)
        return nav unless nav == :not_navigation

        SIGNAL_KEYS.fetch(key) { mutate(key, state, root: root) }
      end

      private_class_method def self.navigate(key, state)
        case key
        when *UP        then state.move_up
        when *DOWN      then state.move_down
        when *PAGE_UP   then state.move_up(10)
        when *PAGE_DOWN then state.move_down(10)
        when *HOME_KEY  then state.move_first
        when *END_KEY   then state.move_last
        else return :not_navigation
        end
        nil
      end

      private_class_method def self.mutate(key, state, root: nil)
        case key
        when 'g' then apply_generate(state, root: root)
        when 'G' then apply_generate_alt(state)
        when 'b' then apply_ar_batch(state, root: root)
        when 't' then apply_template(state)
        when 'o' then apply_from_op(state)
        when 'c' then state.clear_entry(state.current)
        when 'T' then template_all(state)
        when 'R' then generate_suggested(state, root: root)
        when 'O' then from_op_all(state)
        end
        nil
      end

      private_class_method def self.apply_generate(state, root: nil)
        entry = state.current
        if entry.hint == :ar_encryption
          apply_ar_batch(state, root: root)
        else
          val = Generators.default_for(entry.hint, root: root)
          state.set_entry(entry, value: val.to_s, source: :generate) if val
        end
      end

      private_class_method def self.apply_generate_alt(state)
        entry = state.current
        return if entry.hint == :ar_encryption

        val = Generators.alternative_for(entry.hint)
        state.set_entry(entry, value: val.to_s, source: :generate_alt) if val
      end

      private_class_method def self.apply_ar_batch(state, root: nil)
        keys = Generators.ar_encryption_keys(root)
        return unless keys

        keys.each do |key, val|
          entry = state.entries.find { |e| e.key == key }
          state.set_entry(entry, value: val.to_s, source: :ar_batch) if entry
        end
      end

      private_class_method def self.apply_template(state)
        entry = state.current
        return unless entry.placeholder

        state.set_entry(entry, value: entry.placeholder.to_s, source: :template)
      end

      private_class_method def self.apply_from_op(state)
        entry = state.current
        val   = entry.op_value
        state.set_entry(entry, value: val.to_s, source: :from_op) if val
      end

      private_class_method def self.template_all(state)
        state.entries.each do |entry|
          next if entry.set? || entry.placeholder.nil?

          state.set_entry(entry, value: entry.placeholder.to_s, source: :template)
        end
      end

      private_class_method def self.generate_suggested(state, root: nil)
        apply_ar_batch(state, root: root) if state.entries.any? { |e| e.hint == :ar_encryption && !e.set? }

        state.entries.each do |entry|
          next if entry.set? || entry.hint.nil? || entry.hint == :ar_encryption

          val = Generators.bulk_for(entry.hint)
          state.set_entry(entry, value: val.to_s, source: :generate) if val
        end
      end

      private_class_method def self.from_op_all(state)
        state.entries.each do |entry|
          next if entry.set? || entry.op_value.nil?

          state.set_entry(entry, value: entry.op_value.to_s, source: :from_op)
        end
      end
    end
  end
end
