# frozen_string_literal: true

require_relative 'test_helper'
require 'open3'

class GeneratorsTest < Minitest::Test
  G = EasyCreds::Generators

  # Minimal stand-in for a Process::Status (avoids the ostruct dependency,
  # which is no longer a default gem on Ruby 4.0+).
  def status(success)
    Object.new.tap { |o| o.define_singleton_method(:success?) { success } }
  end

  # --- scalar generators ---

  def test_secret_key_base_returns_128_char_hex
    val = G.secret_key_base
    assert_equal 128, val.length
    assert_match(/\A[0-9a-f]+\z/, val)
  end

  def test_devise_secret_key_returns_128_char_hex
    val = G.devise_secret_key
    assert_equal 128, val.length
    assert_match(/\A[0-9a-f]+\z/, val)
  end

  def test_crypt_secret_is_at_least_32_chars
    val = G.crypt_secret
    assert_operator val.length, :>=, 32
    assert_match(/\A[0-9a-f]+\z/, val)
  end

  def test_random_hex_returns_correct_length
    assert_equal 64, G.random_hex(32).length # hex doubles the byte count
  end

  def test_random_alpha_returns_alphanumeric
    val = G.random_alpha(32)
    assert_equal 32, val.length
    assert_match(/\A[A-Za-z0-9]+\z/, val)
  end

  # --- hint_for ---

  def test_hint_for_secret_key_base
    assert_equal :secret_key_base, G.hint_for('secret_key_base')
  end

  def test_hint_for_devise_secret_key
    assert_equal :devise_secret_key, G.hint_for('devise_secret_key')
  end

  def test_hint_for_crypt_secret
    assert_equal :crypt_secret, G.hint_for('crypt_secret')
  end

  def test_hint_for_ar_encryption_keys
    assert_equal :ar_encryption, G.hint_for('active_record_encryption.primary_key')
    assert_equal :ar_encryption, G.hint_for('active_record_encryption.deterministic_key')
    assert_equal :ar_encryption, G.hint_for('active_record_encryption.key_derivation_salt')
  end

  def test_hint_for_unknown_key_returns_nil
    assert_nil G.hint_for('databases.primary.password')
    assert_nil G.hint_for('some_random_key')
  end

  # --- rails_secret ---

  def test_rails_secret_returns_hex_on_successful_shell_out
    hex = SecureRandom.hex(64)
    Open3.stub(:capture3, [hex, '', status(true)]) do
      assert_equal hex, G.rails_secret(root: '/tmp')
    end
  end

  def test_rails_secret_falls_back_on_failure
    Open3.stub(:capture3, ['', 'error', status(false)]) do
      val = G.rails_secret(root: '/tmp')
      assert_equal 128, val.length
      assert_match(/\A[0-9a-f]+\z/, val)
    end
  end

  def test_rails_secret_falls_back_on_exception
    Open3.stub(:capture3, ->(*) { raise 'oops' }) do
      assert_equal 128, G.rails_secret(root: '/tmp').length
    end
  end

  def test_rails_secret_with_nil_root_skips_shell_out
    val = G.rails_secret(root: nil)
    assert_equal 128, val.length
    assert_match(/\A[0-9a-f]+\z/, val)
  end

  # --- ar_encryption_keys ---

  def test_ar_encryption_keys_with_nil_root_returns_random_keys
    keys = G.ar_encryption_keys(nil)
    assert_kind_of Hash, keys
    assert_equal 3, keys.size
    assert keys.key?('active_record_encryption.primary_key')
    assert keys.key?('active_record_encryption.deterministic_key')
    assert keys.key?('active_record_encryption.key_derivation_salt')
  end

  def test_ar_encryption_keys_parses_rails_output
    output = <<~YAML
      Add this to your credentials...

      active_record_encryption:
        primary_key: aaa
        deterministic_key: bbb
        key_derivation_salt: ccc
    YAML
    Open3.stub(:capture3, [output, '', status(true)]) do
      keys = G.ar_encryption_keys('/tmp')
      assert_equal 'aaa', keys['active_record_encryption.primary_key']
      assert_equal 'bbb', keys['active_record_encryption.deterministic_key']
      assert_equal 'ccc', keys['active_record_encryption.key_derivation_salt']
    end
  end

  def test_ar_encryption_keys_falls_back_on_failure
    Open3.stub(:capture3, ['', 'boom', status(false)]) do
      keys = G.ar_encryption_keys('/tmp')
      assert_equal 3, keys.size
      assert_match(/\A[0-9a-f]{64}\z/, keys['active_record_encryption.primary_key'])
    end
  end

  # --- default_for ---

  def test_default_for_secret_key_base_uses_rails_secret
    G.stub(:rails_secret, 'stubbed') do
      assert_equal 'stubbed', G.default_for(:secret_key_base, root: '/tmp')
    end
  end

  def test_default_for_devise_secret_key_uses_rails_secret
    G.stub(:rails_secret, 'stubbed') do
      assert_equal 'stubbed', G.default_for(:devise_secret_key, root: '/tmp')
    end
  end

  def test_default_for_crypt_secret_uses_rails_secret
    G.stub(:rails_secret, 'stubbed') do
      assert_equal 'stubbed', G.default_for(:crypt_secret, root: '/tmp')
    end
  end

  def test_default_for_ar_encryption_uses_ar_encryption_keys
    G.stub(:ar_encryption_keys, { 'k' => 'v' }) do
      assert_equal({ 'k' => 'v' }, G.default_for(:ar_encryption, root: '/tmp'))
    end
  end

  def test_default_for_nil_root_falls_back_without_raising
    val = G.default_for(:secret_key_base, root: nil)
    assert_equal 128, val.length
    assert_match(/\A[0-9a-f]+\z/, val)
  end

  def test_default_for_unknown_hint_returns_value
    val = G.default_for(:unknown_hint)
    assert_equal 64, val.length
  end

  # --- alternative_for / bulk_for (pure SecureRandom) ---

  def test_alternative_for_secret_key_base_returns_128_char_hex
    val = G.alternative_for(:secret_key_base)
    assert_equal 128, val.length
    assert_match(/\A[0-9a-f]+\z/, val)
  end

  def test_alternative_for_nil_returns_alphanumeric
    val = G.alternative_for(nil)
    assert_equal 32, val.length
    assert_match(/\A[A-Za-z0-9]+\z/, val)
  end

  def test_bulk_for_secret_key_base_returns_128_char_hex
    val = G.bulk_for(:secret_key_base)
    assert_equal 128, val.length
  end

  def test_bulk_for_ar_encryption_returns_nil
    assert_nil G.bulk_for(:ar_encryption)
  end
end
