# frozen_string_literal: true

require 'pastel'
require 'tty-screen'

module EasyCreds
  module Theme
    module_function

    # Calvin S figlet — "easy_creds" in 3 rows × 29 cols
    BANNER_ART = [
      '┌─┐┌─┐┌─┐┬ ┬  ┌─┐┬─┐┌─┐ ┬ ┌─┐',
      '├─ ├─┤└─┐└┬┘  │  ├┬ ├─ ┌─┤└─┐',
      '└─┘└─┘└─┘ ┴   └─┘┴  └─┘└─┘└─┘'
    ].freeze

    ICONS = {
      ok: '✔',
      warn: '⚠',
      error: '✖',
      info: 'ℹ',
      push: '↑',
      pull: '↓',
      modified: '⇅',
      added: '↗',
      removed: '↙',
      lock: '⚙',
      vault: '▪',
      key: '◆',
      sync: '↔'
    }.freeze

    SPINNERS = %w[⠋ ⠙ ⠸ ⠴ ⠦ ⠧ ⠇ ⠏].freeze

    def pastel
      @pastel ||= Pastel.new
    end

    # 24-bit true-color helpers — Midnight design system
    def ok(str)      = "\e[38;2;140;227;156m#{str}\e[0m"   # #8ce39c green
    def warn(str)    = "\e[38;2;245;207;123m#{str}\e[0m"   # #f5cf7b amber
    def error(str)   = "\e[38;2;255;122;139m#{str}\e[0m"   # #ff7a8b red
    def accent(str)  = "\e[38;2;122;162;255m#{str}\e[0m"   # #7aa2ff blue
    def info(str)    = accent(str)
    def dim(str)     = pastel.dim(str)
    def bold(str)    = pastel.bold(str)
    def header(str)  = "\e[1m\e[38;2;122;162;255m#{str}\e[0m"
    def env_tag(str) = accent(str)
    def key_tag(str) = accent(str)

    def change_color(kind)
      case kind
      when :added    then ok(ICONS[:added])
      when :removed  then error(ICONS[:removed])
      when :modified then warn(ICONS[:modified])
      end
    end

    # ── Rounded box-drawing helpers ────────────────────────────────────────
    def box_top(width)    = dim("╭#{'─' * [width - 2, 0].max}╮")
    def box_bottom(width) = dim("╰#{'─' * [width - 2, 0].max}╯")
    def box_h(width)      = dim('─' * width)
    def box_side          = dim('│')

    # Kbd-cap key hint: [k] desc
    def kbd(key) = "#{dim('[')}" + accent(key) + "#{dim(']')}"

    # Traffic-light title bar: ● ● ●   title   status
    def title_bar(env_label, width, status: nil)
      lights     = "#{error('●')} #{warn('●')} #{ok('●')}"
      lights_vis = 5
      right_str  = status ? dim(status) : ''
      right_vis  = status ? strip_ansi(right_str).length : 0
      title_str  = "\e[1m\e[38;2;122;162;255m#{env_label}\e[0m"
      title_vis  = env_label.length
      pad_total  = [width - lights_vis - 2 - right_vis - title_vis - 2, 0].max
      pad_left   = pad_total / 2
      pad_right  = pad_total - pad_left
      "  #{lights}#{' ' * pad_left}#{title_str}#{' ' * pad_right}#{right_str}"
    end

    def banner(vault, envs)
      width   = [TTY::Screen.width, 78].min
      inner_w = width - 4  # '│ ' on left + ' │' on right

      lines = [
        "  #{header("#{ICONS[:lock]}  easy_creds")}  #{dim('credentials ↔ 1Password sync')}",
        '',
        "  #{dim('vault')}    #{vault ? bold(vault) : dim('(not set)')}",
        "  #{dim('envs')}     #{envs.any? ? envs.map { |e| env_tag(e) }.join(dim(' · ')) : dim('—')}"
      ]

      rows = lines.map { |l| "#{box_side} #{rpad(l, inner_w)} #{box_side}" }
      ([box_top(width)] + rows + [box_bottom(width)]).join("\n")
    end

    def section(title)
      puts ''
      puts bold(title)
      puts dim('─' * [TTY::Screen.width, 60].min)
    end

    # Shell-prompt line: user@host ~/cwd [git-branch]
    def tprompt_line
      user   = ENV.fetch('USER', ENV.fetch('USERNAME', 'user'))
      host   = ENV.fetch('HOSTNAME', `hostname -s 2>/dev/null`.strip)
      host   = host.split('.').first
      host   = 'localhost' if host.to_s.empty?
      cwd    = Dir.pwd.gsub(Dir.home, '~')
      branch = `git rev-parse --abbrev-ref HEAD 2>/dev/null`.strip
      out    = "#{ok(user)}#{dim('@')}#{accent(host)} #{dim(cwd)}"
      out   += " #{dim("[#{branch}]")}" unless branch.empty?
      out
    end

    def success(msg) = puts("  #{ok(ICONS[:ok])}  #{msg}")
    def failure(msg) = puts("  #{error(ICONS[:error])}  #{msg}")
    def notice(msg)  = puts("  #{accent(ICONS[:info])}  #{msg}")
    def warning(msg) = puts("  #{warn(ICONS[:warn])}  #{msg}")

    def strip_ansi(str)
      str.gsub(/\e\[[0-9;]*[mJHABCDsuK]/, '')
    end

    def rpad(str, width)
      str + (' ' * [width - strip_ansi(str).length, 0].max)
    end
  end
end
