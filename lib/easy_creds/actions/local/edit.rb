# frozen_string_literal: true

module EasyCreds
  module Actions
    module Local
      module Edit
        def self.call(ctx)
          Actions::Edit.call(ctx, local: true)
        end
      end
    end
  end
end
