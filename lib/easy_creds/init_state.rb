# frozen_string_literal: true

module EasyCreds
  class Entry
    attr_accessor :key, :placeholder, :hint, :value, :source

    def initialize(key:, placeholder:, hint:, op_value: nil)
      @key         = key
      @placeholder = placeholder
      @hint        = hint
      @op_value    = op_value
      @value       = nil
      @source      = :unset
    end

    def set? = source != :unset
    attr_reader :op_value

    def masked_value
      return nil unless value

      len = value.to_s.length
      "#{'●' * [len, 8].min} (#{len} chars)"
    end
  end

  class InitState
    attr_reader   :entries, :op_values
    attr_accessor :cursor, :scroll_offset, :dirty

    def initialize(entries:, op_values: {})
      @entries       = entries
      @op_values     = op_values
      @cursor        = 0
      @scroll_offset = 0
      @dirty         = false
    end

    def current   = entries[cursor]
    def set_count = entries.count(&:set?)
    def total     = entries.size

    def move_up(steps = 1)   = @cursor = [@cursor - steps, 0].max
    def move_down(steps = 1) = @cursor = [@cursor + steps, entries.size - 1].min
    def move_first       = @cursor = 0
    def move_last        = @cursor = entries.size - 1

    def set_entry(entry, value:, source:)
      entry.value  = value
      entry.source = source
      @dirty       = true
    end

    def clear_entry(entry)
      entry.value  = nil
      entry.source = :unset
    end

    def adjust_scroll(cursor_tree_idx, content_rows)
      @scroll_offset = cursor_tree_idx if cursor_tree_idx < @scroll_offset
      @scroll_offset = cursor_tree_idx - content_rows + 1 if cursor_tree_idx >= @scroll_offset + content_rows
      @scroll_offset = [@scroll_offset, 0].max
    end
  end
end
