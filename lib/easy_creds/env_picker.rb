# frozen_string_literal: true

require 'pathname'

module EasyCreds
  module EnvPicker
    def self.available(project_or_root)
      dir = if project_or_root.respond_to?(:environments_dir)
              project_or_root.environments_dir
            else
              Pathname.new(project_or_root.to_s).join('config/environments')
            end

      return ['default'] if dir.nil? || !dir.exist?

      envs = dir.glob('*.rb').map { |f| f.basename('.rb').to_s }.sort
      envs.empty? ? ['default'] : envs
    end

    def self.default_index(envs, default_env)
      envs.index(default_env) || 0
    end
  end
end
