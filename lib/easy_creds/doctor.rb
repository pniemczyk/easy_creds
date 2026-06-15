# frozen_string_literal: true

module EasyCreds
  class Doctor
    def initialize(root: nil, verbose: false)
      @root    = root ? Pathname.new(root) : detect_root
      @verbose = verbose
      @checks  = []
    end

    def run
      check_op_installed
      check_op_signed_in
      check_vault
      check_project
      check_gitignore

      print_summary
      @checks.all? { |c| c[:ok] }
    end

    private

    def check_op_installed
      ok = system('which op > /dev/null 2>&1')
      add_check('op CLI installed', ok, ok ? nil : 'Install with: brew install 1password-cli')
    end

    def check_op_signed_in
      return add_check('op signed in', false, 'op not installed') unless op_available?

      email = `op whoami --format=json 2>/dev/null`.then { |raw| parse_email(raw) }
      add_check('op signed in', !email.nil?, email ? nil : 'Run: op signin', email)
    end

    def check_vault
      return add_check('vault reachable', false, 'op not signed in') unless op_signed_in?

      config = ConfigLoader.load(@root)
      vault  = config.vault
      return add_check('vault configured', false, 'No vault set. Run: easy_creds init') unless vault

      `op vault get #{vault.shellescape} 2>/dev/null`
      add_check("vault #{vault}", $CHILD_STATUS.success?, $CHILD_STATUS.success? ? nil : "Vault '#{vault}' not found")
    end

    def check_project
      rails = @root.join('config/application.rb').exist?
      kind  = rails ? "Rails (#{@root})" : "Standalone (#{File.basename(@root)})"
      add_check("project detected: #{kind}", true)
    end

    def check_gitignore
      io = CredentialsIO.new(@root)
      ok = io.gitignore_has_rule?
      add_check('credentials/*.key in .gitignore', ok,
                ok ? nil : 'Run: easy_creds install  or  bin/rails easy_creds:install')
    end

    def add_check(label, passed, hint = nil, detail = nil)
      @checks << { label: label, ok: passed, hint: hint, detail: detail }
      icon = passed ? Theme.ok(Theme::ICONS[:ok]) : Theme.warn(Theme::ICONS[:warn])
      line = "  #{icon}  #{label}"
      line += "  #{Theme.dim(detail)}" if detail && @verbose
      puts line
      puts "     #{Theme.dim("→ #{hint}")}" if hint && !passed
    end

    def print_summary
      puts ''
      failures = @checks.reject { |c| c[:ok] }
      if failures.empty?
        Theme.success('All checks passed')
      else
        Theme.failure("#{failures.size} check(s) failed")
      end
    end

    def op_available?
      @checks.find { |c| c[:label] == 'op CLI installed' }&.dig(:ok)
    end

    def op_signed_in?
      @checks.find { |c| c[:label] == 'op signed in' }&.dig(:ok)
    end

    def parse_email(raw)
      data = JSON.parse(raw)
      data['email']
    rescue JSON::ParserError, TypeError
      nil
    end

    def detect_root
      dir = Pathname.new(Dir.pwd)
      dir = dir.parent until dir.root? || dir.join('config/application.rb').exist?
      dir.root? ? Pathname.new(Dir.pwd) : dir
    end
  end
end
