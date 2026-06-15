# frozen_string_literal: true

module EasyCreds
  module Templates
    class Renderer
      def initialize(template)
        @template = template
      end

      def customise(prompt)
        return @template if @template.empty?

        result = {}
        @template.each do |section, value|
          next unless prompt.yes?("Include section '#{section}'?", default: true)

          result[section] = value.is_a?(Hash) ? customise_section(section, value, prompt) : value
        end
        result
      end

      private

      def customise_section(section, hash, prompt)
        hash.transform_values do |val|
          val.is_a?(String) ? maybe_placeholder(section, val, prompt) : val
        end
      end

      def maybe_placeholder(section, val, prompt)
        return val unless val.to_s.start_with?('<', 'CHANGE_')

        prompt.yes?("Keep placeholder for '#{section}'?", default: true) ? val : nil
      end
    end
  end
end
