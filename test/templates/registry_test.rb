# frozen_string_literal: true

require_relative '../test_helper'

class TemplatesRegistryTest < Minitest::Test
  include EasyCredsTestHelper

  def registry
    @registry ||= EasyCreds::Templates::Registry.new
  end

  def test_list_includes_bundled_templates
    names = registry.list
    assert_includes names, :'rails-fullstack'
    assert_includes names, :'rails-api'
    assert_includes names, :'microservice-minimal'
  end

  def test_load_returns_hash
    tpl = registry.load(:'rails-fullstack')
    assert_kind_of Hash, tpl
    assert tpl.key?('secret_key_base')
  end

  def test_load_raises_for_unknown_template
    assert_raises(ArgumentError) { registry.load(:nonexistent) }
  end

  def test_user_defined_returns_false_for_bundled
    assert_equal false, registry.user_defined?(:'rails-api')
  end

  def test_user_template_overrides_bundled
    templates_dir = File.join(@tmpdir, 'templates')
    FileUtils.mkdir_p(templates_dir)
    File.write(File.join(templates_dir, 'rails-api.yml'), "custom_key: value\n")

    reg = EasyCreds::Templates::Registry.new(global_dir: @tmpdir)
    assert reg.user_defined?(:'rails-api')
    assert_equal({ 'custom_key' => 'value' }, reg.load(:'rails-api'))
  end

  def test_list_includes_default_beastmode
    names = registry.list
    assert_includes names, :'default-beastmode'
  end

  def test_path_for_returns_bundled_path
    path = registry.path_for(:'rails-fullstack')
    assert path.end_with?('rails-fullstack.yml')
    assert File.exist?(path)
  end

  def test_path_for_user_overrides_bundled
    templates_dir = File.join(@tmpdir, 'templates')
    FileUtils.mkdir_p(templates_dir)
    user_file = File.join(templates_dir, 'rails-api.yml')
    File.write(user_file, "custom: true\n")

    reg = EasyCreds::Templates::Registry.new(global_dir: @tmpdir)
    assert_equal user_file, reg.path_for(:'rails-api')
  end

  def test_delete_removes_user_template
    templates_dir = File.join(@tmpdir, 'templates')
    FileUtils.mkdir_p(templates_dir)
    path = File.join(templates_dir, 'mytemplate.yml')
    File.write(path, "x: 1\n")

    reg = EasyCreds::Templates::Registry.new(global_dir: @tmpdir)
    assert reg.user_defined?(:mytemplate)
    reg.delete(:mytemplate)
    refute File.exist?(path)
  end

  def test_delete_raises_for_bundled_template
    assert_raises(ArgumentError) { registry.delete(:'rails-api') }
  end

  def test_configuration_default_template_is_default
    assert_equal :default, EasyCreds::Configuration.new.default_template
  end
end
