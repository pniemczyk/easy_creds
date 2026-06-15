# frozen_string_literal: true

module EasyCreds
  # Rails integration — loaded automatically when Rails::Railtie is defined.
  # Registers the credentials:sync, easy_creds:install, and easy_creds:onboard
  # rake tasks without booting the full Rails environment upfront.
  class Railtie < ::Rails::Railtie
    rake_tasks { load File.expand_path('../../tasks/easy_creds.rake', __dir__) }
  end
end
