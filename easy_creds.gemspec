# frozen_string_literal: true

require_relative 'lib/easy_creds/version'

Gem::Specification.new do |spec|
  spec.name        = 'easy_creds'
  spec.version     = EasyCreds::VERSION
  spec.authors     = ['Pawel Niemczyk']
  spec.email       = ['pniemczyk.info@gmail.com']
  spec.summary     = 'Interactive TUI to sync encrypted credentials with 1Password'
  spec.description = 'Onboarding wizard, encrypted-credentials TUI, and 1Password sync. Works inside Rails or standalone.'
  spec.license     = 'MIT'
  spec.homepage    = 'https://github.com/pniemczyk/easy_creds'
  spec.required_ruby_version = '>= 3.2.0'
  spec.metadata['rubygems_mfa_required'] = 'true'
  spec.metadata['homepage_uri']      = 'https://github.com/pniemczyk/easy_creds'
  spec.metadata['source_code_uri']   = 'https://github.com/pniemczyk/easy_creds/tree/main'
  spec.metadata['documentation_uri'] = 'https://pniemczyk.github.io/easy_creds/'
  spec.metadata['changelog_uri']     = 'https://github.com/pniemczyk/easy_creds/blob/main/CHANGELOG.md'
  spec.metadata['bug_tracker_uri']   = 'https://github.com/pniemczyk/easy_creds/issues'

  spec.files = Dir[
    'lib/**/*.rb',
    'lib/**/*.rake',
    'lib/**/*.yml',
    'lib/**/*.tt',
    'exe/*',
    'README.md',
    'CHANGELOG.md',
    'LICENSE.txt'
  ]
  spec.bindir        = 'exe'
  spec.executables   = ['easy_creds']
  spec.require_paths = ['lib']

  spec.add_dependency 'activesupport', '>= 7.0'
  spec.add_dependency 'thor',          '~> 1.3'
  spec.add_dependency 'tty-prompt',    '~> 0.23'
  spec.add_dependency 'tty-spinner',   '~> 0.9'
  spec.add_dependency 'tty-table',     '~> 0.12'
  spec.add_dependency 'tty-box',       '~> 0.7'
  spec.add_dependency 'tty-screen',    '~> 0.8'
  spec.add_dependency 'tty-cursor',    '~> 0.7'
  spec.add_dependency 'tty-reader',    '~> 0.9'
  spec.add_dependency 'pastel',        '~> 0.8'

  spec.add_development_dependency 'minitest',  '~> 5.20'
  spec.add_development_dependency 'rake',      '~> 13.0'
  spec.add_development_dependency 'simplecov', '~> 0.22'
end
