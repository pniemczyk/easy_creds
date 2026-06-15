# frozen_string_literal: true

require_relative 'test_helper'

class CliSmokeTest < Minitest::Test
  def test_version_command_prints_semver
    output = capture_io { EasyCreds::ThorCLI.start(['version']) }.first
    assert_match(/\d+\.\d+\.\d+/, output)
  end

  def test_version_matches_gem_version
    output = capture_io { EasyCreds::ThorCLI.start(['version']) }.first
    assert_includes output, EasyCreds::VERSION
  end
end
