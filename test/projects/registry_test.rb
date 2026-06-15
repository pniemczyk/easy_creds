# frozen_string_literal: true

require_relative '../test_helper'

class ProjectsRegistryTest < Minitest::Test
  include EasyCredsTestHelper

  def setup
    super
    EasyCreds.configure { |c| c.global_dir = @tmpdir }
    @registry = EasyCreds::Projects::Registry.load
  end

  def test_load_returns_empty_registry_when_file_missing
    assert_equal [], @registry.projects
  end

  def test_register_creates_entry
    proj = @registry.register(name: 'myapp', path: @tmpdir, kind: :rails)
    assert_equal 'myapp', proj.name
    assert_equal @tmpdir,  proj.path
    assert_equal :rails,   proj.kind
    assert_nil proj.github_url
  end

  def test_register_persists_to_disk
    @registry.register(name: 'myapp', path: @tmpdir, kind: :standalone)
    reloaded = EasyCreds::Projects::Registry.load
    assert_equal 1, reloaded.projects.size
    assert_equal 'myapp', reloaded.projects.first.name
  end

  def test_register_is_idempotent_for_same_path
    @registry.register(name: 'first',  path: @tmpdir, kind: :rails)
    @registry.register(name: 'second', path: @tmpdir, kind: :rails)
    assert_equal 1, @registry.projects.size
  end

  def test_find_by_path_exact_match
    @registry.register(name: 'myapp', path: @tmpdir, kind: :rails)
    found = @registry.find_by_path(@tmpdir)
    assert_equal 'myapp', found.name
  end

  def test_find_by_path_normalises_trailing_slash
    @registry.register(name: 'myapp', path: @tmpdir, kind: :rails)
    assert_equal 'myapp', @registry.find_by_path("#{@tmpdir}/").name
  end

  def test_find_by_path_returns_nil_for_unknown
    assert_nil @registry.find_by_path('/nonexistent/path')
  end

  def test_find_containing_deepest_match
    parent = @tmpdir
    child  = File.join(@tmpdir, 'child')
    FileUtils.mkdir_p(child)

    @registry.register(name: 'parent', path: parent, kind: :standalone)
    @registry.register(name: 'child',  path: child,  kind: :standalone)

    found = @registry.find_containing(File.join(child, 'some', 'nested', 'dir'))
    assert_equal 'child', found.name
  end

  def test_find_containing_returns_nil_when_no_match
    assert_nil @registry.find_containing('/some/random/path')
  end

  def test_touch_updates_last_seen_at
    @registry.register(name: 'app', path: @tmpdir, kind: :rails)
    proj = @registry.find_by_path(@tmpdir)
    original_time = proj.last_seen_at

    sleep 0.01
    @registry.touch(proj)

    updated = @registry.find_by_path(@tmpdir)
    assert updated.last_seen_at > original_time
  end

  def test_remove_drops_entry
    @registry.register(name: 'app', path: @tmpdir, kind: :rails)
    proj = @registry.find_by_path(@tmpdir)
    @registry.remove(proj)

    assert_nil @registry.find_by_path(@tmpdir)
    assert_equal 0, @registry.projects.size
  end

  def test_prune_missing_removes_nonexistent_paths
    ghost_path = File.join(@tmpdir, 'ghost')
    real_path  = File.join(@tmpdir, 'real')
    FileUtils.mkdir_p(real_path)

    @registry.register(name: 'ghost', path: ghost_path, kind: :standalone)
    @registry.register(name: 'real',  path: real_path,  kind: :standalone)

    gone = @registry.prune_missing!
    assert_equal 1, gone.size
    assert_equal 'ghost', gone.first.name
    assert_equal 1, @registry.projects.size
    assert_equal 'real', @registry.projects.first.name
  end

  def test_prune_missing_returns_empty_when_all_exist
    @registry.register(name: 'app', path: @tmpdir, kind: :rails)
    gone = @registry.prune_missing!
    assert_equal [], gone
  end

  def test_projects_project_exists_on_disk
    proj = EasyCreds::Projects::Project.new(
      name: 'app', path: @tmpdir, kind: :rails,
      github_url: nil, template: nil, last_seen_at: nil, registered_at: nil
    )
    assert proj.exists_on_disk?
  end

  def test_projects_project_display_path_substitutes_home
    proj = EasyCreds::Projects::Project.new(
      name: 'app', path: Dir.home, kind: :rails,
      github_url: nil, template: nil, last_seen_at: nil, registered_at: nil
    )
    assert_equal '~', proj.display_path
  end

  def test_save_sets_permissions_600
    @registry.register(name: 'app', path: @tmpdir, kind: :rails)
    path = EasyCreds::Projects::Registry.registry_path
    assert_equal 0o600, File.stat(path).mode & 0o777
  end
end
