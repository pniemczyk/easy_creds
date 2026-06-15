# frozen_string_literal: true

module EasyCreds
  module Flatten
    def self.dot(hash, prefix = nil)
      hash.each_with_object({}) do |(key, value), result|
        full_key = prefix ? "#{prefix}.#{key}" : key.to_s
        if value.is_a?(Hash)
          result.merge!(dot(value, full_key))
        else
          result[full_key] = value
        end
      end
    end

    def self.unflatten(flat)
      flat.each_with_object({}) do |(key, value), result|
        parts = key.to_s.split('.')
        leaf  = parts.pop
        node  = parts.reduce(result) { |acc, part| acc[part.to_sym] ||= {} }
        node[leaf.to_sym] = value
      end
    end
  end
end
