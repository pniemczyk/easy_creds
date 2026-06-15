# frozen_string_literal: true

module EasyCreds
  module Actions
    module Local
      module EditorEdit
        def self.call(ctx)
          Actions::EditorEdit.call(ctx, local: true)
        end
      end
    end
  end
end
