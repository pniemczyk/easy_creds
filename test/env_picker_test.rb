# frozen_string_literal: true

require_relative 'test_helper'

class EnvPickerTest < Minitest::Test
  include EasyCredsTestHelper

  def test_returns_environments_from_config_dir
    root = rails_root
    %w[staging production].each do |env|
      FileUtils.touch(File.join(root, 'config', 'environments', "#{env}.rb"))
    end

    envs = EasyCreds::EnvPicker.available(root)
    assert_includes envs, 'staging'
    assert_includes envs, 'production'
  end

  def test_includes_all_env_files
    root = rails_root
    FileUtils.touch(File.join(root, 'config', 'environments', 'staging.rb'))

    envs = EasyCreds::EnvPicker.available(root)
    assert_includes envs, 'development'
    assert_includes envs, 'production'
    assert_includes envs, 'staging'
  end

  def test_returns_default_when_no_environments_dir
    envs = EasyCreds::EnvPicker.available(@tmpdir)
    assert_equal ['default'], envs
  end
end
