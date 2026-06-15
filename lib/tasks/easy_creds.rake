# frozen_string_literal: true

namespace :credentials do
  desc 'Interactive TUI to sync Rails credentials with the configured provider'
  task :sync do
    require 'easy_creds'
    EasyCreds::CLI.start(project: EasyCreds::Project.detect(Rails.root))
  end
end

namespace :easy_creds do
  desc 'Install overlay initializer + gitignore rules (idempotent)'
  task :install do
    require 'easy_creds'
    EasyCreds::Installer.new(Rails.root).run
  end

  desc 'Run the per-project onboarding wizard'
  task :onboard do
    require 'easy_creds'
    EasyCreds::Onboarding::Runner.start(project: EasyCreds::Project.detect(Rails.root))
  end
end
