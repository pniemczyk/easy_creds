# frozen_string_literal: true

module EasyCreds
  class Configuration
    attr_accessor :global_dir,
                  :default_provider,
                  :default_vault,
                  :templates_dir,
                  :default_template,
                  :editor,
                  :log_level,
                  :schema_version

    def initialize
      @global_dir       = File.expand_path('~/.easy_creds')
      @default_provider = :onepassword
      @default_vault    = nil
      @templates_dir    = nil
      @default_template = :default
      @editor           = ENV['VISUAL'] || ENV.fetch('EDITOR', nil)
      @log_level        = :debug
      @schema_version   = 1
    end

    def resolved_templates_dir
      @templates_dir || File.join(global_dir, 'templates')
    end

    def self.load_file(path)
      return Configuration.new unless File.exist?(path)

      raw = YAML.safe_load_file(path) || {}
      cfg = Configuration.new
      cfg.global_dir       = raw['global_dir']       if raw['global_dir']
      cfg.default_vault    = raw['default_vault']
      cfg.default_provider = (raw['default_provider']&.to_sym || :onepassword)
      cfg.default_template = (raw['default_template']&.to_sym || :default)
      cfg.templates_dir    = raw['templates_dir']
      cfg.editor           = raw['editor'] || ENV['VISUAL'] || ENV.fetch('EDITOR', nil)
      cfg.log_level        = (raw['log_level']&.to_sym || :debug)
      cfg.schema_version   = raw['schema_version'] || 1
      cfg
    end

    def self.write_file!(cfg, path)
      data = {
        'schema_version'   => 2,
        'global_dir'       => cfg.global_dir,
        'default_vault'    => cfg.default_vault,
        'default_provider' => cfg.default_provider.to_s,
        'default_template' => cfg.default_template.to_s,
        'templates_dir'    => cfg.templates_dir,
        'editor'           => cfg.editor,
        'log_level'        => cfg.log_level.to_s
      }.compact
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, data.to_yaml)
      FileUtils.chmod(0o600, path)
    end
  end

  class << self
    def config
      @config ||= Configuration.new
    end

    def configure
      yield config
    end

    def reset_config!
      @config = Configuration.new
    end

    def load_global_config!
      path = File.join(config.global_dir, 'config.yml')
      @config = Configuration.load_file(path)
    end

    def ensure_default_template!
      dest = File.join(config.resolved_templates_dir, 'default.yml')
      return if File.exist?(dest)

      src = File.join(Templates::Registry::BUNDLED_DIR, 'default-beastmode.yml')
      return unless File.exist?(src)

      FileUtils.mkdir_p(File.dirname(dest))
      FileUtils.cp(src, dest)
    end
  end
end
