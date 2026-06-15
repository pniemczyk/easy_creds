# frozen_string_literal: true

require_relative 'test_helper'

class ConfigurationTest < Minitest::Test
  include EasyCredsTestHelper

  def test_default_global_dir
    assert_equal File.expand_path('~/.easy_creds'), EasyCreds.config.global_dir
  end

  def test_configure_block_sets_values
    EasyCreds.configure do |cfg|
      cfg.default_vault = 'my-vault'
    end
    assert_equal 'my-vault', EasyCreds.config.default_vault
  end

  def test_reset_config_restores_defaults
    EasyCreds.configure { |cfg| cfg.default_vault = 'x' }
    EasyCreds.reset_config!
    assert_nil EasyCreds.config.default_vault
  end
end
