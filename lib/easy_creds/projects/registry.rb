# frozen_string_literal: true

module EasyCreds
  module Projects
    Project = Data.define(
      :name, :path, :kind, :github_url, :template, :last_seen_at, :registered_at
    ) do
      def exists_on_disk? = File.directory?(path)
      def display_path    = path.sub(Dir.home, '~')
      def rails?          = kind == :rails

      def to_h_yaml
        {
          'name'          => name,
          'path'          => path,
          'kind'          => kind.to_s,
          'github_url'    => github_url,
          'template'      => template&.to_s,
          'last_seen_at'  => last_seen_at&.iso8601,
          'registered_at' => registered_at&.iso8601
        }.compact
      end
    end

    class Registry
      def self.registry_path
        File.join(EasyCreds.config.global_dir, 'projects.yml')
      end

      def self.load
        path = registry_path
        unless File.exist?(path)
          return new({ 'schema_version' => 1, 'projects' => [] })
        end

        data = YAML.safe_load_file(path) ||
               { 'schema_version' => 1, 'projects' => [] }
        new(data)
      end

      def initialize(data)
        @data     = data
        @projects = (data['projects'] || []).map { |h| build(h) }
      end

      attr_reader :projects

      def find_by_path(path)
        norm = File.expand_path(path.to_s)
        @projects.find { |p| File.expand_path(p.path) == norm }
      end

      def find_containing(cwd)
        norm = File.expand_path(cwd.to_s)
        @projects
          .select { |p| norm == File.expand_path(p.path) || norm.start_with?(File.expand_path(p.path) + '/') }
          .max_by { |p| p.path.length }
      end

      def register(name:, path:, kind:, github_url: nil, template: nil)
        norm = File.expand_path(path.to_s)
        existing = find_by_path(norm)
        if existing
          touch(existing)
          return existing
        end

        now  = Time.now.utc
        proj = Project.new(
          name: name, path: norm, kind: kind.to_sym,
          github_url: github_url.presence, template: template&.to_sym,
          last_seen_at: now, registered_at: now
        )
        @projects << proj
        save!
        proj
      end

      def touch(project)
        idx = @projects.index { |p| p.path == project.path }
        return unless idx

        @projects[idx] = project.with(last_seen_at: Time.now.utc)
        save!
        @projects[idx]
      end

      def remove(project)
        @projects.reject! { |p| p.path == project.path }
        save!
      end

      def prune_missing!
        gone = @projects.reject(&:exists_on_disk?)
        return [] if gone.empty?

        gone_paths = gone.map(&:path).to_set
        @projects.reject! { |p| gone_paths.include?(p.path) }
        save!
        gone
      end

      def save!
        path = self.class.registry_path
        FileUtils.mkdir_p(File.dirname(path))
        out = { 'schema_version' => 1, 'projects' => @projects.map(&:to_h_yaml) }
        File.write(path, out.to_yaml)
        FileUtils.chmod(0o600, path)
      end

      private

      def build(h)
        Project.new(
          name:          h['name'] || File.basename(h['path'].to_s),
          path:          h['path'].to_s,
          kind:          (h['kind'] || 'standalone').to_sym,
          github_url:    h['github_url'],
          template:      h['template']&.to_sym,
          last_seen_at:  parse_time(h['last_seen_at']),
          registered_at: parse_time(h['registered_at'])
        )
      end

      def parse_time(val)
        return nil unless val
        return val if val.is_a?(Time)

        Time.parse(val.to_s)
      rescue ArgumentError
        nil
      end
    end
  end
end
