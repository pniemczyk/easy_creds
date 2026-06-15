# frozen_string_literal: true

# rubocop:disable Metrics/AbcSize, Metrics/MethodLength

require 'tty-reader'
require 'tty-cursor'
require 'tty-screen'

module EasyCreds
  module Views
    module InitTree
      MAX_WIDTH   = 120
      MIN_LEFT_W  = 32
      MAX_LEFT_W  = 54
      HEADER_ROWS = 2
      FOOTER_ROWS = 2

      SOURCE_TAG = {
        unset:        ['○', 'unset',  :dim],
        template:     ['▾', 'tmpl',   :dim],
        generate:     ['⚡', 'gen',    :ok],
        generate_alt: ['⚡', 'alt',    :ok],
        from_op:      ['☁', 'op',     :info],
        manual:       ['✎', 'manual', :warn],
        ar_batch:     ['⚡', 'batch',  :ok]
      }.freeze

      def self.run(state, ctx)
        reader    = TTY::Reader.new(interrupt: :signal)
        show_help = false

        print TTY::Cursor.hide
        redraw(state, ctx, show_help: show_help)

        loop do
          key    = reader.read_keypress(nonblock: false)
          signal = InitDispatch.handle(key, state, root: ctx.root)

          case signal
          when :manual_entry
            print TTY::Cursor.show
            val = ctx.prompt.ask('  Value (input hidden): ') { |q| q.echo(false) }
            print TTY::Cursor.hide
            state.set_entry(state.current, value: val, source: :manual) if val.present?
          when :toggle_help
            show_help = !show_help
          when :save
            return :saved
          when :quit
            return :aborted unless state.dirty

            print TTY::Cursor.show
            system('clear')
            return :aborted unless ctx.prompt.yes?('  Quit without saving?', default: false)

            print TTY::Cursor.hide
          end

          redraw(state, ctx, show_help: show_help)
        end
      rescue Interrupt
        :aborted
      ensure
        print TTY::Cursor.show
        print TTY::Cursor.move_to(0, 0)
        print TTY::Cursor.clear_screen_down
      end

      def self.build_tree_rows(entries)
        seen_groups = {}
        rows = []
        entries.each do |entry|
          parts = entry.key.split('.')
          group = parts.size > 1 ? parts.first : nil
          leaf  = parts.size > 1 ? parts[1..].join('.') : parts.first
          if group && !seen_groups[group]
            seen_groups[group] = true
            rows << { kind: :header, label: group }
          end
          indent = group ? 4 : 2
          rows << { kind: :entry, label: leaf, entry: entry, indent: indent }
        end
        rows
      end

      def self.redraw(state, ctx, show_help:)
        width        = [TTY::Screen.width, MAX_WIDTH].min
        height       = TTY::Screen.height
        content_rows = [height - HEADER_ROWS - FOOTER_ROWS, 4].max

        # Right pane is wider (~56%) per design: left ratio 1.1, right 1.4
        left_w  = (width * 0.44).to_i.clamp(MIN_LEFT_W, MAX_LEFT_W)
        right_w = width - left_w - 1

        tree_rows     = build_tree_rows(state.entries)
        cursor_tree_i = tree_rows.index { |r| r[:kind] == :entry && r[:entry] == state.current } || 0
        state.adjust_scroll(cursor_tree_i, content_rows)

        visible_rows = tree_rows[state.scroll_offset, content_rows] || []
        right_rows   = show_help ? help_right_rows(right_w) : detail_right_rows(state, right_w)

        buf = +''
        buf << "\e[H\e[J"

        # Traffic-light title bar
        set_c  = state.set_count == state.total ? state.set_count.to_s : state.set_count.to_s
        status = "#{state.set_count}/#{state.total} set"
        buf << "#{Theme.title_bar("init · #{ctx.env}", width, status: status)}\n"
        buf << "#{Theme.box_h(width)}\n"

        content_rows.times do |i|
          left_row  = build_left_row(visible_rows[i], state, left_w)
          right_row = right_rows[i] || ''
          buf << "#{left_row}#{Theme.box_side}#{rpad(right_row, right_w)}\n"
        end

        buf << "#{Theme.box_h(width)}\n"
        buf << footer_line(state, width, show_help)

        print buf
      end

      private_class_method def self.build_left_row(row_data, state, width)
        return ' ' * width unless row_data

        if row_data[:kind] == :header
          label = Theme.dim("  ▾ #{row_data[:label]}")
          return rpad(label, width)
        end

        entry  = row_data[:entry]
        indent = row_data[:indent]
        cursor = entry == state.current

        icon, tag_label, color_m = SOURCE_TAG.fetch(entry.source, SOURCE_TAG[:unset])
        badge = "#{Theme.public_send(color_m, icon)} #{Theme.dim(tag_label)}"

        prefix = cursor ? Theme.accent('› ') : '  '
        leaf   = row_data[:label]
        leaf_w = width - indent - badge_visible_length - 4
        line   = (' ' * indent) + prefix + rpad(leaf, [leaf_w, 4].max) + badge

        line
      end

      private_class_method def self.badge_visible_length
        8
      end

      private_class_method def self.detail_right_rows(state, width)
        entry = state.current
        rows  = []

        rows << ''
        rows << "  #{Theme.bold(entry.key)}"
        rows << "  #{Theme.dim('─' * [width - 4, 20].min)}"
        rows << ''

        icon, label, color_m = SOURCE_TAG.fetch(entry.source, SOURCE_TAG[:unset])
        status_str = Theme.public_send(color_m, "#{icon} #{label}")
        masked     = Theme.dim(entry.masked_value || '—')
        rows << "  #{Theme.dim('Status  ')} #{status_str} #{masked}"
        rows << ''

        rows << "  #{Theme.dim('Hint    ')} #{Theme.accent(":#{entry.hint}")}" if entry.hint

        if entry.placeholder
          ph_display = entry.placeholder.to_s[0, [width - 14, 20].max]
          rows << "  #{Theme.dim('Template')} #{Theme.dim(ph_display)}"
        end

        op_str = entry.op_value ? Theme.ok('available') : Theme.dim('—')
        rows << "  #{Theme.dim('Remote  ')} #{op_str}"

        rows << ''
        rows << "  #{Theme.dim('Actions ──────────────────')}"
        is_ar = entry.hint == :ar_encryption
        g_action   = is_ar ? Theme.dim('generate (use [b] for AR)') : ('generate  ' + Theme.dim('(default)'))
        alt_action = is_ar ? Theme.dim('n/a') : ('alt generate  ' + Theme.dim('(hex64)'))
        rows << "  #{Theme.kbd('g')} #{g_action}"
        rows << "  #{Theme.kbd('G')} #{alt_action}"
        rows << "  #{Theme.kbd('b')} #{Theme.ok('ar_encryption batch')}  #{Theme.dim('(3 keys)')}"
        rows << "  #{Theme.kbd('t')} use template placeholder"
        op_action = entry.op_value ? 'use 1Password value' : Theme.dim('1Password value  (—)')
        rows << "  #{Theme.kbd('o')} #{op_action}"
        rows << "  #{Theme.kbd('m')} enter manually  #{Theme.dim('(hidden)')}"
        rows << "  #{Theme.kbd('c')} clear / reset to unset"
        rows
      end

      private_class_method def self.help_right_rows(width)
        rows = []
        rows << ''
        rows << "  #{Theme.bold('Keyboard shortcuts')}"
        rows << "  #{Theme.dim('─' * [width - 4, 20].min)}"
        rows << ''
        rows << "  #{Theme.bold('Navigate')}"
        rows << "  #{Theme.kbd('↑')} #{Theme.dim('/')} #{Theme.kbd('↓')}  #{Theme.dim('or')}  #{Theme.kbd('k')} #{Theme.dim('/')} #{Theme.kbd('j')}    move cursor"
        rows << "  #{Theme.kbd('PgUp')} #{Theme.kbd('PgDn')}      jump 10 rows"
        rows << "  #{Theme.kbd('Home')} #{Theme.kbd('End')}        first / last entry"
        rows << ''
        rows << "  #{Theme.bold('Fill single entry')}"
        rows << "  #{Theme.kbd('g')}  generate (default strategy)"
        rows << "  #{Theme.kbd('G')}  alt generate  #{Theme.dim('(SecureRandom hex64)')}"
        rows << "  #{Theme.kbd('b')}  AR encryption batch  #{Theme.dim('(3 keys)')}"
        rows << "  #{Theme.kbd('t')}  use template placeholder"
        rows << "  #{Theme.kbd('o')}  use 1Password remote value"
        rows << "  #{Theme.kbd('m')}  enter manually  #{Theme.dim('(hidden input)')}"
        rows << "  #{Theme.kbd('c')}  clear / reset to unset"
        rows << ''
        rows << "  #{Theme.bold('Fill all unset')}"
        rows << "  #{Theme.kbd('T')}  template all"
        rows << "  #{Theme.kbd('R')}  generate all with hints"
        rows << "  #{Theme.kbd('O')}  1Password fill all"
        rows << ''
        rows << "  #{Theme.bold('Session')}"
        rows << "  #{Theme.kbd('s')}  save and write .yml.enc"
        rows << "  #{Theme.kbd('q')}  quit  #{Theme.dim('(confirm if unsaved)')}"
        rows << "  #{Theme.kbd('?')}  toggle this help"
        rows
      end

      private_class_method def self.footer_line(state, width, show_help)
        pct    = state.total.zero? ? 0 : (state.set_count * 100 / state.total)
        bar_w  = 10
        filled = (bar_w * pct / 100).round
        bar    = Theme.ok('█' * filled) + Theme.dim('░' * (bar_w - filled))
        count  = Theme.dim("#{state.set_count}/#{state.total}")

        if show_help
          hint = "  #{bar} #{count}   #{Theme.kbd('?')} #{Theme.dim('hide help')}\n"
        else
          keys = [
            ['↑↓', 'nav'], ['g', 'gen'], ['G', 'alt'], ['b', 'batch'],
            ['t', 'tmpl'], ['m', 'enter'], ['c', 'clear'], ['?', 'help']
          ].map { |k, l| "#{Theme.kbd(k)} #{Theme.dim(l)}" }.join('  ')
          hint = "  #{bar} #{count}   #{keys}\n"
        end
        hint
      end

      private_class_method def self.rpad(str, width)
        vl = str.gsub(/\e\[[0-9;]*[mJHABCDsuK]/, '').length
        str + (' ' * [width - vl, 0].max)
      end
    end
  end
end

# rubocop:enable Metrics/AbcSize, Metrics/MethodLength
