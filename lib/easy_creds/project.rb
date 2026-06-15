# frozen_string_literal: true

module EasyCreds
  # Detects whether the current working directory is a Rails project or a
  # standalone directory, and exposes project-scoped paths (credentials dir,
  # log dir, etc.) to the rest of the gem without coupling to Rails constants.
  module Project
    # Returns a Rails or Standalone project object for the given path.
    def self.detect(cwd = Dir.pwd)
      root = find_rails_root(Pathname.new(cwd.to_s))
      root ? Project::Rails.new(root: root) : build_standalone(cwd)
    end

    def self.build_standalone(cwd)
      slug       = Pathname.new(cwd.to_s).basename.to_s.gsub(/[^a-z0-9_-]/i, '-').downcase
      global_dir = Pathname.new(EasyCreds.config.global_dir).expand_path
      Standalone.new(root: Pathname.new(cwd.to_s), slug: slug, global_dir: global_dir)
    end
    private_class_method :build_standalone

    def self.find_rails_root(dir)
      until dir.root?
        return dir if dir.join('config/application.rb').exist?

        dir = dir.parent
      end
      nil
    end
    private_class_method :find_rails_root

    # Represents a Rails application project.
    class Rails
      attr_reader :root

      def initialize(root:)
        @root = Pathname.new(root.to_s)
      end

      def rails? = true
      def standalone? = false

      def log_dir         = @root.join('log')
      def credentials_dir = @root.join('config/credentials')
      def environments_dir = @root.join('config/environments')
      def gitignore_path  = @root.join('.gitignore')
      def git_repo?       = @root.join('.git').exist?
      def example_template_path = credentials_dir.join('example.yml')
      def config_file_path = @root.join('config/easy_creds.yml')
      def slug = @root.basename.to_s
    end

    # Represents a non-Rails directory (standalone usage).
    class Standalone
      attr_reader :root, :slug, :global_dir

      def initialize(root:, slug:, global_dir:)
        @root       = Pathname.new(root.to_s)
        @slug       = slug
        @global_dir = Pathname.new(global_dir.to_s)
      end

      def rails? = false
      def standalone? = true

      def log_dir          = @global_dir.join('log')
      def credentials_dir  = @global_dir.join('projects', slug)
      def environments_dir = nil
      def gitignore_path   = @root.join('.gitignore')
      def git_repo?        = @root.join('.git').exist?
      def example_template_path = credentials_dir.join('example.yml')
      def config_file_path = nil
    end
  end
end
