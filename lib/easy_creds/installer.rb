# frozen_string_literal: true

module EasyCreds
  class Installer
    INITIALIZER_PATH = 'config/initializers/00_credentials_local_overlay.rb'
    GITIGNORE_PATH   = '.gitignore'
    GITIGNORE_RULE   = "/config/credentials/*.key\n"

    INITIALIZER_CONTENT = <<~RUBY
      # frozen_string_literal: true

      # Merge config/credentials/<env>_local.yml.enc on top of the base credentials.
      # The local overlay is gitignored and never pushed to 1Password — use it for
      # machine-specific overrides (e.g. a local database URL different from staging).
      require 'easy_creds/overlay'
      EasyCreds::Overlay.apply!(Rails.application)
    RUBY

    def initialize(root)
      @root = Pathname.new(root)
    end

    def run
      install_initializer
      install_gitignore
    end

    private

    def install_initializer
      target = @root.join(INITIALIZER_PATH)
      if target.exist?
        Theme.notice("#{INITIALIZER_PATH} already exists — skipped")
        return
      end

      target.parent.mkpath
      target.write(INITIALIZER_CONTENT)
      Theme.success("Created #{INITIALIZER_PATH}")
    end

    def install_gitignore
      gitignore = @root.join(GITIGNORE_PATH)
      content   = gitignore.exist? ? gitignore.read : ''

      if content.include?('credentials/*.key')
        Theme.notice('.gitignore already has credentials/*.key rule — skipped')
        return
      end

      File.open(gitignore, 'a') { |f| f.write(GITIGNORE_RULE) }
      Theme.success('Added /config/credentials/*.key to .gitignore')
    end
  end
end
