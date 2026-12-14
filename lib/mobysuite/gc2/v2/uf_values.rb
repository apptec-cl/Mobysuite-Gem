module Mobysuite
  module GC2
    module V2
      class UfValues < Resource
        def list(filters = {})
          get('uf-values', filters)
        end
      end
    end
  end
end
