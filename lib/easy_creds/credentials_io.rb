# frozen_string_literal: true

require 'yaml'
require 'pathname'
require 'securerandom'
require 'active_support/encrypted_configuration'

module EasyCreds
  class CredentialsIO
    GITIGNORE_RULE       = '/config/credentials/*.key'
    LOCAL_GITIGNORE_RULE = '/config/credentials/*_local.yml.enc'

    def initialize(root, git_repo: true)
      @root     = Pathname.new(root)
      @git_repo = git_repo
    end

    def read(env, local: false)
      content = configuration(env, local: local).read
      return {} if content.blank?

      YAML.safe_load(content, symbolize_names: true, permitted_classes: [Symbol, Date, Time]) || {}
    rescue ActiveSupport::EncryptedFile::MissingKeyError
      {}
    end

    def write(env, hash, local: false)
      configuration(env, local: local).write(hash.deep_stringify_keys.to_yaml)
    end

    def key_exists?(env, local: false)
      key_path(env, local: local).exist?
    end

    def key_value(env, local: false)
      key_path(env, local: local).read.strip
    rescue Errno::ENOENT
      nil
    end

    def write_key(env, value, local: false)
      path = key_path(env, local: local)
      path.dirname.mkpath
      path.write(value)
      path.chmod(0o600)
    end

    def ensure_key!(env, local: false)
      return if key_exists?(env, local: local)

      write_key(env, SecureRandom.hex(16), local: local)
    end

    def read_raw(env, local: false)
      content = configuration(env, local: local).read
      content.presence || "--- {}\n"
    rescue ActiveSupport::EncryptedFile::MissingKeyError
      "--- {}\n"
    end

    def write_raw(env, yaml_str, local: false)
      configuration(env, local: local).write(yaml_str)
    end

    def enc_exists?(env, local: false)
      enc_path(env, local: local).exist?
    end

    def gitignore_has_rule?
      return false unless @git_repo

      gitignore_path.exist? && gitignore_path.read.include?(GITIGNORE_RULE)
    end

    def add_gitignore_rule!
      return unless @git_repo

      gitignore_path.open('a') { |f| f.puts("\n#{GITIGNORE_RULE}") }
    end

    def gitignore_has_local_rule?
      return false unless @git_repo

      gitignore_path.exist? && gitignore_path.read.include?(LOCAL_GITIGNORE_RULE)
    end

    def add_local_gitignore_rule!
      return unless @git_repo
      return if gitignore_has_local_rule?

      gitignore_path.open('a') { |f| f.puts('', LOCAL_GITIGNORE_RULE) }
    end

    def example_template
      path = @root.join('config/credentials/example.yml')
      return {} unless path.exist?

      YAML.safe_load(path.read, symbolize_names: true) || {}
    rescue Psych::SyntaxError
      {}
    end

    private

    def gitignore_path
      @root.join('.gitignore')
    end

    def configuration(env, local: false)
      ActiveSupport::EncryptedConfiguration.new(
        config_path: enc_path(env, local: local).to_s,
        key_path: key_path(env, local: local).to_s,
        env_key: local ? 'RAILS_MASTER_KEY_LOCAL_UNUSED' : 'RAILS_MASTER_KEY',
        raise_if_missing_key: false
      )
    end

    def enc_path(env, local: false)
      suffix = local ? '_local' : ''
      @root.join("config/credentials/#{env}#{suffix}.yml.enc")
    end

    def key_path(env, local: false)
      suffix = local ? '_local' : ''
      @root.join("config/credentials/#{env}#{suffix}.key")
    end
  end
end
