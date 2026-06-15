# frozen_string_literal: true

require 'securerandom'
require 'open3'
require 'yaml'

module EasyCreds
  module Generators
    KNOWN = {
      /\bsecret_key_base\b/ => :secret_key_base,
      /\bdevise_secret_key\b/ => :devise_secret_key,
      /\bcrypt_secret\b/ => :crypt_secret,
      /active_record_encryption\./ => :ar_encryption
    }.freeze

    def self.hint_for(key)
      KNOWN.each { |pattern, name| return name if key.match?(pattern) }
      nil
    end

    def self.secret_key_base = SecureRandom.hex(64)
    def self.devise_secret_key = SecureRandom.hex(64)
    def self.crypt_secret      = SecureRandom.hex(32)
    def self.random_hex(len = 32)   = SecureRandom.hex(len)
    def self.random_alpha(len = 32) = SecureRandom.alphanumeric(len)

    # Rails-derived Active Record Encryption keys via `rails db:encryption:init`.
    # Falls back to independent SecureRandom keys when run outside a Rails
    # project (nil root) or when the shell-out fails.
    def self.ar_encryption_keys(root = nil)
      return random_ar_encryption_keys if root.nil?

      stdout, _stderr, status = Open3.capture3(
        'bundle', 'exec', 'rails', 'db:encryption:init',
        chdir: root.to_s
      )
      return random_ar_encryption_keys unless status.success?

      # Output looks like:
      #   active_record_encryption:
      #     primary_key: ...
      #     deterministic_key: ...
      #     key_derivation_salt: ...
      section = stdout[/active_record_encryption:.*\z/m]
      return random_ar_encryption_keys unless section

      data  = YAML.safe_load(section)
      inner = data&.dig('active_record_encryption') || {}
      return random_ar_encryption_keys if inner.empty?

      inner.transform_keys { |k| "active_record_encryption.#{k}" }
    rescue StandardError => e
      warn "⚠️  db:encryption:init failed: #{e.message}"
      random_ar_encryption_keys
    end

    def self.random_ar_encryption_keys
      {
        'active_record_encryption.primary_key' => SecureRandom.hex(32),
        'active_record_encryption.deterministic_key' => SecureRandom.hex(32),
        'active_record_encryption.key_derivation_salt' => SecureRandom.hex(32)
      }
    end

    # Shells out to `rails secret` (canonical secret_key_base style).
    # Falls back to SecureRandom on a nil root or any failure.
    def self.rails_secret(root: nil)
      return SecureRandom.hex(64) if root.nil?

      stdout, _err, status = Open3.capture3(
        'bundle', 'exec', 'rails', 'secret',
        chdir: root.to_s
      )
      return SecureRandom.hex(64) unless status.success?

      line = stdout.lines.find { |l| l.strip =~ /\A[0-9a-f]{64,}\z/ }
      line ? line.strip : SecureRandom.hex(64)
    rescue StandardError
      SecureRandom.hex(64)
    end

    def self.default_for(hint, root: nil)
      case hint
      when :secret_key_base, :devise_secret_key, :crypt_secret
        rails_secret(root: root)
      when :ar_encryption
        ar_encryption_keys(root)
      else
        random_hex(32)
      end
    end

    def self.alternative_for(hint)
      case hint
      when :secret_key_base, :devise_secret_key then random_hex(64)
      when :crypt_secret then random_hex(32)
      else random_alpha(32)
      end
    end

    def self.bulk_for(hint)
      case hint
      when :secret_key_base, :devise_secret_key then random_hex(64)
      when :ar_encryption then nil
      else random_hex(32)
      end
    end

    def self.generate(hint, root: nil)
      default_for(hint, root: root)
    end
  end
end
