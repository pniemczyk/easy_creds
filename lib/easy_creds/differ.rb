# frozen_string_literal: true

module EasyCreds
  module Differ
    Change = Data.define(:kind, :key, :side)
    # kind: :added (remote-only), :removed (local-only), :modified (differs)
    # side: :local, :remote, :both

    def self.compare(local:, remote:)
      local_flat  = Flatten.dot(local)
      remote_flat = Flatten.dot(remote)
      all_keys    = (local_flat.keys | remote_flat.keys).sort

      all_keys.each_with_object([]) do |key, changes|
        change = classify_change(key, local_flat, remote_flat)
        changes << change if change
      end
    end

    def self.classify_change(key, local_flat, remote_flat)
      kind, side = change_kind(
        local_flat.key?(key), remote_flat.key?(key),
        local_flat[key], remote_flat[key]
      )
      Change.new(kind: kind, key: key, side: side) if kind
    end
    private_class_method :classify_change

    def self.change_kind(in_local, in_remote, local_val, remote_val)
      return %i[removed local] if in_local && !in_remote
      return %i[added remote] if !in_local && in_remote

      %i[modified both] if local_val.to_s != remote_val.to_s
    end
    private_class_method :change_kind

    def self.empty?(changes)
      changes.empty?
    end
  end
end
