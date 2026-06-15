# frozen_string_literal: true

module EasyCreds
  module Providers
    # Abstract interface all EasyCreds providers must implement.
    # Subclasses raise NotImplementedError for any unimplemented method.
    class Base
      def initialize(config: nil, logger: nil)
        @config = config
        @logger = logger
      end

      def signed_in?                               = raise(NotImplementedError, "#{self.class}#signed_in?")
      def account_email                            = raise(NotImplementedError, "#{self.class}#account_email")
      def vault_exists?                            = raise(NotImplementedError, "#{self.class}#vault_exists?")
      def create_vault(name)                       = raise(NotImplementedError, "#{self.class}#create_vault")
      def item(env)                                = raise(NotImplementedError, "#{self.class}#item")
      def item_exists?(env)                        = raise(NotImplementedError, "#{self.class}#item_exists?")
      def create_item(env, fields)                 = raise(NotImplementedError, "#{self.class}#create_item")
      def update_item(env, all_fields)             = raise(NotImplementedError, "#{self.class}#update_item")
      def read_credentials_key(env, item)          = raise(NotImplementedError, "#{self.class}#read_credentials_key")
      def write_credentials_key(env, value, item)  = raise(NotImplementedError, "#{self.class}#write_credentials_key")
    end
  end
end
