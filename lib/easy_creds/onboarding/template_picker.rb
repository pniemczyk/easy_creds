# frozen_string_literal: true

module EasyCreds
  module Onboarding
    class TemplatePicker
      def self.choose(prompt:, global_dir: nil)
        new(prompt: prompt, global_dir: global_dir).choose
      end

      def initialize(prompt:, global_dir: nil)
        @prompt     = prompt
        @global_dir = global_dir
      end

      def choose
        registry = Templates::Registry.new(global_dir: @global_dir)
        choices  = build_choices(registry)
        name     = @prompt.select('Select a template:', choices, cycle: true)
        name == :blank ? {} : registry.load(name)
      end

      private

      def build_choices(registry)
        choices = registry.list.map { |name| { name: display_name(name, registry), value: name } }
        choices << { name: 'custom (blank)', value: :blank }
        choices
      end

      def display_name(name, registry)
        source = registry.user_defined?(name) ? Theme.ok('user') : Theme.dim('built-in')
        "#{name.to_s.ljust(30)} #{source}"
      end
    end
  end
end
