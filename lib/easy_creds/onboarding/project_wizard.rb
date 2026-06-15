# frozen_string_literal: true

module EasyCreds
  module Onboarding
    class ProjectWizard
      def self.run(prompt:, root: nil, force: false, non_interactive: false)
        new(prompt: prompt, root: root, force: force,
            non_interactive: non_interactive).run
      end

      def initialize(prompt:, root: nil, force: false, non_interactive: false)
        @prompt          = prompt
        @root            = root ? Pathname.new(root) : detect_root
        @force           = force
        @non_interactive = non_interactive
        @rails           = @root.join('config/application.rb').exist?
      end

      def run
        show_detected_mode
        template   = pick_template
        dest       = pick_destination_path
        customised = customise(template)
        write_example(customised, dest)
        offer_bootstrap if @rails && !@non_interactive
      end

      private

      def show_detected_mode
        mode = @rails ? Theme.ok("Rails (#{@root})") : Theme.info("Standalone (#{slug})")
        puts ''
        puts "  #{Theme.dim('Project:')} #{mode}"
        puts ''
      end

      def pick_template
        global_dir = EasyCreds.config.global_dir
        if @non_interactive
          Templates::Registry.new(global_dir: global_dir).load(:default)
        else
          TemplatePicker.choose(prompt: @prompt, global_dir: global_dir)
        end
      end

      def pick_destination_path
        choices  = destination_choices
        dest_key = @non_interactive ? :project : @prompt.select('Save example to:', choices, cycle: true)
        resolve_dest(dest_key)
      end

      def destination_choices
        global_dir = EasyCreds.config.global_dir
        choices = []
        choices << { name: "project  — #{@root}/config/credentials/example.yml", value: :project } if @rails
        choices << { name: "global   — #{global_dir}/projects/#{slug}/example.yml", value: :global }
        choices
      end

      def resolve_dest(dest_key)
        global_dir = EasyCreds.config.global_dir
        if dest_key == :project
          @root.join('config/credentials/example.yml')
        else
          Pathname.new(File.join(global_dir, 'projects', slug, 'example.yml'))
        end
      end

      def customise(template)
        return template if @non_interactive

        renderer = Templates::Renderer.new(template)
        renderer.customise(@prompt)
      end

      def write_example(template, dest)
        if dest.exist? && !@force
          Theme.failure("#{dest} already exists. Use --force to overwrite.")
          return
        end

        dest.parent.mkpath
        dest.write(template.to_yaml)
        Theme.success("Wrote #{dest}")
      end

      def offer_bootstrap
        return unless @prompt.yes?('Bootstrap config/credentials/development.yml.enc now?', default: false)

        io = CredentialsIO.new(@root)
        io.ensure_key!('development') unless io.key_exists?('development')
        Theme.success('Key generated at config/credentials/development.key')
      end

      def slug
        File.basename(@root)
      end

      def detect_root
        dir = Pathname.new(Dir.pwd)
        dir = dir.parent until dir.root? || dir.join('config/application.rb').exist?
        dir.root? ? Pathname.new(Dir.pwd) : dir
      end
    end
  end
end
