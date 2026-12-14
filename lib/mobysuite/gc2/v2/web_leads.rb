module Mobysuite
  module GC2
    module V2
      class WebLeads < Resource
        def create(data)
          write('web-leads', data)
        end
      end
    end
  end
end
