# frozen_string_literal: true

require_relative 'test_helper'

class ConfigurationLoadTest < Minitest::Test
  include EasyCredsTestHelper

  def test_dot_load_file_returns_defaults_when_file_missing
    cfg = EasyCreds::Configuration.load_file('/nonexistent/path/config.yml')
    assert_equal :default,       cfg.default_template
    assert_equal :onepassword,   cfg.default_provider
    assert_equal :debug,         cfg.log_level
    assert_nil cfg.default_vault
  end

  def test_dot_load_file_hydrates_from_yaml
    path = write_config(
      'default_vault'    => 'MyVault',
      'default_provider' => 'onepassword',
      'default_template' => 'rails-fullstack',
      'log_level'        => 'info',
      'schema_version'   => 2
    )
    cfg = EasyCreds::Configuration.load_file(path)
    assert_equal 'MyVault',          cfg.default_vault
    assert_equal :'rails-fullstack', cfg.default_template
    assert_equal :onepassword,       cfg.default_provider
    assert_equal :info,              cfg.log_level
    assert_equal 2,                  cfg.schema_version
  end

  def test_dot_load_file_fills_defaults_for_v1_file
    path = write_config('default_vault' => 'OldVault', 'global_dir' => @tmpdir)
    cfg  = EasyCreds::Configuration.load_file(path)
    assert_equal 'OldVault',    cfg.default_vault
    assert_equal :default,      cfg.default_template
    assert_equal :onepassword,  cfg.default_provider
    assert_equal 1,             cfg.schema_version
  end

  def test_dot_write_file_creates_readable_yaml
    cfg              = EasyCreds::Configuration.new
    cfg.default_vault    = 'TestVault'
    cfg.default_template = :'rails-api'

    path = File.join(@tmpdir, 'config.yml')
    EasyCreds::Configuration.write_file!(cfg, path)

    assert File.exist?(path)
    data = YAML.safe_load_file(path)
    assert_equal 'TestVault', data['default_vault']
    assert_equal 'rails-api', data['default_template']
    assert_equal 2,           data['schema_version']
  end

  def test_dot_write_file_sets_permissions_600
    cfg  = EasyCreds::Configuration.new
    path = File.join(@tmpdir, 'config.yml')
    EasyCreds::Configuration.write_file!(cfg, path)
    assert_equal 0o600, File.stat(path).mode & 0o777
  end

  def test_round_trip_load_write_load
    cfg1              = EasyCreds::Configuration.new
    cfg1.default_vault    = 'RoundTrip'
    cfg1.default_template = :default
    cfg1.editor           = 'nvim'

    path = File.join(@tmpdir, 'config.yml')
    EasyCreds::Configuration.write_file!(cfg1, path)
    cfg2 = EasyCreds::Configuration.load_file(path)

    assert_equal cfg1.default_vault,    cfg2.default_vault
    assert_equal cfg1.default_template, cfg2.default_template
    assert_equal cfg1.editor,           cfg2.editor
  end

  def test_load_global_config_bang_hydrates_module_config
    path = File.join(@tmpdir, 'config.yml')
    EasyCreds.configure { |c| c.global_dir = @tmpdir }
    write_config_at(path, 'default_vault' => 'FromFile', 'schema_version' => 2)

    EasyCreds.load_global_config!
    assert_equal 'FromFile', EasyCreds.config.default_vault
  end

  def test_default_template_is_default_not_rails_fullstack
    assert_equal :default, EasyCreds::Configuration.new.default_template
  end

  def test_ensure_default_template_seeds_file
    EasyCreds.configure { |c| c.global_dir = @tmpdir }
    FileUtils.mkdir_p(File.join(@tmpdir, 'templates'))

    EasyCreds.ensure_default_template!

    dest = File.join(@tmpdir, 'templates', 'default.yml')
    assert File.exist?(dest), "expected default.yml to be seeded at #{dest}"
    content = File.read(dest)
    assert_match 'secret_key_base', content
  end

  def test_ensure_default_template_does_not_overwrite_existing
    EasyCreds.configure { |c| c.global_dir = @tmpdir }
    dest = File.join(@tmpdir, 'templates', 'default.yml')
    FileUtils.mkdir_p(File.dirname(dest))
    File.write(dest, "my: custom\n")

    EasyCreds.ensure_default_template!

    assert_equal "my: custom\n", File.read(dest)
  end

  private

  def write_config(data)
    path = File.join(@tmpdir, 'config.yml')
    write_config_at(path, data)
    path
  end

  def write_config_at(path, data)
    File.write(path, data.to_yaml)
    path
  end
end
