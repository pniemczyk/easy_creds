# frozen_string_literal: true

require 'active_support/encrypted_configuration'
require 'active_support/ordered_options'
require 'active_support/core_ext/hash/deep_merge'
require 'active_support/core_ext/hash/keys'

module EasyCreds
  module Overlay
    # Merge config/credentials/<env>_local.yml.enc on top of the base credentials.
    #
    # Accepts either a Rails application (the form the installer-generated
    # initializer uses) or the explicit (creds, root, env) triple:
    #
    #   EasyCreds::Overlay.apply!(Rails.application)
    #   EasyCreds::Overlay.apply!(Rails.application.credentials, Rails.root, Rails.env)
    #
    # @param app_or_creds [#credentials, #root, #env] a Rails application, or the
    #   credentials object when root/env are supplied explicitly
    # @param root [String, Pathname, nil] project root (omit when passing an app)
    # @param env [String, Symbol, nil] environment name (omit when passing an app)
    # @return [void]
    def self.apply!(app_or_creds, root = nil, env = nil)
      if root.nil? && env.nil?
        app   = app_or_creds
        creds = app.credentials
        root  = app.root
        env   = app.env.to_s
      else
        creds = app_or_creds
        env   = env.to_s
      end

      enc = Pathname.new(root).join("config/credentials/#{env}_local.yml.enc")
      key = Pathname.new(root).join("config/credentials/#{env}_local.key")

      return unless enc.exist? && key.exist?

      overlay = ActiveSupport::EncryptedConfiguration.new(
        config_path: enc.to_s,
        key_path: key.to_s,
        env_key: 'RAILS_MASTER_KEY_LOCAL_UNUSED',
        raise_if_missing_key: false
      ).config.deep_symbolize_keys

      overlay.each do |top_key, value|
        merge_key(creds, top_key, value)
      end
    rescue StandardError => e
      warn "[easy_creds_overlay] skipped: #{e.class}: #{e.message}"
    end

    def self.merge_key(creds, top_key, value)
      if value.is_a?(Hash)
        existing = creds.public_send(top_key)
        base     = existing.respond_to?(:to_h) ? existing.to_h.deep_symbolize_keys : {}
        creds.public_send(:"#{top_key}=", to_ordered_options(base.deep_merge(value)))
      else
        creds.public_send(:"#{top_key}=", value)
      end
    end
    private_class_method :merge_key

    def self.to_ordered_options(hash)
      hash.each_with_object(ActiveSupport::OrderedOptions.new) do |(k, v), opts|
        opts[k] = v.is_a?(Hash) ? to_ordered_options(v) : v
      end
    end
    private_class_method :to_ordered_options
  end
end
