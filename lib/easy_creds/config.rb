# frozen_string_literal: true

require 'yaml'
require 'pathname'

module EasyCreds
  SyncConfig = Data.define(
    :vault,
    :credentials_item,
    :default_env,
    :ignore_keys
  )

  module ConfigLoader
    CONFIG_FILE = 'config/1password.yml'

    DEFAULTS = SyncConfig.new(
      vault: nil,
      credentials_item: 'credentials',
      default_env: 'development',
      ignore_keys: []
    ).freeze

    def self.load(root)
      path = Pathname.new(root).join(CONFIG_FILE)
      return DEFAULTS unless path.exist?

      build_config(YAML.safe_load(path.read, symbolize_names: true) || {})
    end

    def self.build_config(raw)
      SyncConfig.new(**merge_defaults(raw))
    end
    private_class_method :build_config

    def self.merge_defaults(raw)
      items = (raw[:items] || {}).transform_keys(&:to_sym)
      {
        vault: pick(raw[:vault], DEFAULTS.vault),
        credentials_item: pick(items[:credentials_item], DEFAULTS.credentials_item),
        default_env: pick(raw[:default_env], DEFAULTS.default_env),
        ignore_keys: Array(raw[:ignore_keys]).map(&:to_s)
      }
    end
    private_class_method :merge_defaults

    def self.pick(val, default)
      val&.to_s || default
    end
    private_class_method :pick
  end
end
