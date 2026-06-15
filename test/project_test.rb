# frozen_string_literal: true

require_relative 'test_helper'

class ProjectTest < Minitest::Test
  include EasyCredsTestHelper

  def test_detect_rails_when_application_rb_present
    root    = rails_root
    project = EasyCreds::Project.detect(root)
    assert_kind_of EasyCreds::Project::Rails, project
  end

  def test_detect_standalone_when_no_application_rb
    project = EasyCreds::Project.detect(@tmpdir)
    assert_kind_of EasyCreds::Project::Standalone, project
  end

  def test_standalone_slug_is_basename
    project = EasyCreds::Project.detect(@tmpdir)
    assert_equal File.basename(@tmpdir), project.slug
  end

  def test_rails_root_is_pathname
    root    = rails_root
    project = EasyCreds::Project.detect(root)
    assert_kind_of Pathname, project.root
  end
end
