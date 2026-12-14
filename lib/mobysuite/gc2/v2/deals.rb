module Mobysuite
  module GC2
    module V2
      class Deals < Resource
        include Paginated

        def list(filters = {})
          get('deals', filters)
        end
      end
    end
  end
end
