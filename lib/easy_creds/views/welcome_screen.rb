# frozen_string_literal: true

# rubocop:disable Metrics/AbcSize, Metrics/MethodLength

require 'tty-reader'
require 'tty-cursor'
require 'tty-screen'

module EasyCreds
  module Views
    module WelcomeScreen
      MAX_WIDTH    = 100
      PROJECTS_MAX = 6

      # Returns: Projects::Project | :init_here | :templates | :settings | :quit
      def self.run(registry)
        reader   = TTY::Reader.new(interrupt: :signal)
        projects = registry.projects
                           .sort_by { |pr| -(pr.last_seen_at&.to_i || 0) }
                           .first(PROJECTS_MAX)
        cursor   = 0

        print TTY::Cursor.hide
        redraw(projects, cursor)

        loop do
          key = reader.read_keypress(nonblock: false)

          case key
          when "\e[A", 'k'
            cursor = [cursor - 1, 0].max if projects.any?
          when "\e[B", 'j'
            cursor = [cursor + 1, projects.size - 1].min if projects.any?
          when "\r", "\n"
            return projects[cursor] if projects.any?
          when 'i' then return :init_here
          when 't' then return :templates
          when ',' then return :settings
          when 'q' then return :quit
          end

          redraw(projects, cursor)
        end
      rescue Interrupt
        :quit
      ensure
        print TTY::Cursor.show
        print TTY::Cursor.move_to(0, 0)
        print TTY::Cursor.clear_screen_down
      end

      def self.redraw(projects, cursor)
        width = [TTY::Screen.width, MAX_WIDTH].min
        buf   = +''
        buf << "\e[H\e[J"

        buf << draw_banner(width)
        buf << "\n"
        buf << "  #{Theme.tprompt_line}\n\n"

        if projects.any?
          buf << "  #{Theme.dim('── Recent projects ' + '─' * [width - 22, 4].max)}\n\n"
          projects.each_with_index { |pr, i| buf << project_row(pr, i == cursor) }
          buf << "\n"
        end

        buf << draw_tiles(width)

        hints = [['↑↓', 'nav'], ['↵', 'open'], ['i', 'init'], ['t', 'templates'],
                 [',', 'settings'], ['q', 'quit']]
        key_hints = hints.map { |k, l| "#{Theme.kbd(k)} #{Theme.dim(l)}" }.join('  ')
        buf << "  #{Theme.dim('──')} #{key_hints} #{Theme.dim('──')}\n"

        print buf
      end

      def self.draw_banner(width)
        inner = width - 4
        vault = EasyCreds.config.default_vault

        lines = Theme::BANNER_ART.map { |l| "  #{Theme.accent(l)}" }
        lines << ''
        lines << "  #{Theme.dim("v#{EasyCreds::VERSION}  ·  credentials ↔ 1Password sync  ·  vault: #{vault || '(not set)'}")}"

        rows = lines.map { |l| "#{Theme.box_side} #{Theme.rpad(l, inner)} #{Theme.box_side}" }
        "#{Theme.box_top(width)}\n#{rows.join("\n")}\n#{Theme.box_bottom(width)}\n"
      end

      def self.project_row(pr, active)
        miss   = pr.exists_on_disk? ? '' : "  #{Theme.error('✖ missing')}"
        kind   = pr.rails? ? Theme.ok('[rails]') : Theme.accent('[std]')
        seen   = Views::ProjectPicker.relative_time(pr.last_seen_at)
        prefix = active ? "  #{Theme.accent('›')}  " : '     '
        name   = Theme.bold(pr.name.ljust(24))
        path   = Theme.dim(pr.display_path.ljust(32))
        "#{prefix}#{name} #{kind}  #{path}  #{Theme.dim(seen)}#{miss}\n"
      end

      def self.draw_tiles(width)
        inner_w = [(width - 8) / 2, 24].max
        tiles   = [
          { key: 'i', title: 'init here',  desc: 'register this directory'   },
          { key: 't', title: 'templates',  desc: 'manage template library'   },
          { key: ',', title: 'settings',   desc: 'edit global config'        },
          { key: 'q', title: 'quit',       desc: 'exit easy_creds'           }
        ]

        out = +''
        tiles.each_slice(2) do |left, right|
          l_title = "  #{Theme.kbd(left[:key])}  #{Theme.bold(left[:title])}"
          r_title = "  #{Theme.kbd(right[:key])}  #{Theme.bold(right[:title])}"
          l_desc  = "        #{Theme.dim(left[:desc])}"
          r_desc  = "        #{Theme.dim(right[:desc])}"
          top     = Theme.dim("╭#{'─' * inner_w}╮")
          bot     = Theme.dim("╰#{'─' * inner_w}╯")
          sep     = Theme.box_side

          out << "  #{top}  #{top}\n"
          out << "  #{sep}#{Theme.rpad(l_title, inner_w)}#{sep}  #{sep}#{Theme.rpad(r_title, inner_w)}#{sep}\n"
          out << "  #{sep}#{Theme.rpad(l_desc, inner_w)}#{sep}  #{sep}#{Theme.rpad(r_desc, inner_w)}#{sep}\n"
          out << "  #{bot}  #{bot}\n\n"
        end
        out
      end

      private_class_method :redraw, :draw_banner, :project_row, :draw_tiles
    end
  end
end

# rubocop:enable Metrics/AbcSize, Metrics/MethodLength
