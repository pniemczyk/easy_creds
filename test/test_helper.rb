# frozen_string_literal: true

require 'simplecov'
SimpleCov.start do
  add_filter '/test/'
  # Views, actions, providers, CLI, and onboarding wizards require live TTY + op CLI.
  add_filter '/views/'
  add_filter '/actions/'
  add_filter '/providers/'
  add_filter '/onboarding/'
  add_filter 'thor_cli.rb'
  add_filter 'cli.rb'
  add_filter 'doctor.rb'
  add_filter 'installer.rb'
  # Requires ActiveSupport::EncryptedConfiguration — Rails integration only.
  add_filter 'credentials_io.rb'
  add_filter 'overlay.rb'
  # Requires live op CLI + TTY prompt.
  add_filter 'vault_picker.rb'
  minimum_coverage 80
  command_name 'Minitest'
end

require 'minitest/autorun'
require 'tmpdir'
require 'fileutils'
require 'easy_creds'

module EasyCredsTestHelper
  def setup
    EasyCreds.reset_config!
    @tmpdir = Dir.mktmpdir('easy_creds_test_')
  end

  def teardown
    FileUtils.rm_rf(@tmpdir)
  end

  def rails_root(dir = @tmpdir)
    FileUtils.mkdir_p(File.join(dir, 'config', 'environments'))
    FileUtils.touch(File.join(dir, 'config', 'application.rb'))
    FileUtils.touch(File.join(dir, 'config', 'environments', 'development.rb'))
    FileUtils.touch(File.join(dir, 'config', 'environments', 'production.rb'))
    Pathname.new(dir)
  end
end
