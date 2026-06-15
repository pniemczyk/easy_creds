# frozen_string_literal: true

module EasyCreds
  module Templates
    class Registry
      BUNDLED_DIR = File.expand_path('files', __dir__).freeze

      def initialize(global_dir: nil)
        @global_dir = global_dir
      end

      def list
        (bundled_names + user_names).uniq
      end

      def load(name)
        path = user_path(name) || bundled_path(name)
        raise ArgumentError, "Template '#{name}' not found" unless path

        YAML.safe_load_file(path) || {}
      end

      def user_defined?(name)
        user_path(name) ? true : false
      end

      def path_for(name)
        user_path(name) || bundled_path(name)
      end

      def delete(name)
        raise ArgumentError, "Cannot delete bundled template '#{name}'" unless user_defined?(name)

        File.delete(user_path(name))
      end

      private

      def bundled_names
        Dir[File.join(BUNDLED_DIR, '*.yml')].map { |p| File.basename(p, '.yml').to_sym }
      end

      def user_names
        return [] unless @global_dir

        Dir[File.join(@global_dir, 'templates', '*.yml')].map { |p| File.basename(p, '.yml').to_sym }
      end

      def user_path(name)
        return unless @global_dir

        path = File.join(@global_dir, 'templates', "#{name}.yml")
        File.exist?(path) ? path : nil
      end

      def bundled_path(name)
        path = File.join(BUNDLED_DIR, "#{name}.yml")
        File.exist?(path) ? path : nil
      end
    end
  end
end
