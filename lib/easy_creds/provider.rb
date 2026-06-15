# frozen_string_literal: true

module EasyCreds
  # Registry of available secret-storage providers.
  # v1 ships only :onepassword. Future providers (env-var, AWS Secrets Manager,
  # HashiCorp Vault) register here without changing call-sites.
  module Provider
    @registry = {}

    class << self
      def register(name, klass)
        @registry[name.to_sym] = klass
      end

      def fetch(name)
        @registry.fetch(name.to_sym) do
          raise ArgumentError, "Unknown provider '#{name}'. Registered: #{@registry.keys.join(', ')}"
        end
      end

      def build(name, **opts)
        fetch(name).new(**opts)
      end

      def registered
        @registry.keys
      end
    end
  end
end
