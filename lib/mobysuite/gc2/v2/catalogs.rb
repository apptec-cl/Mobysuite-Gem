module Mobysuite
  module GC2
    module V2
      class Catalogs < Resource
        def list
          get('catalogs')
        end

        def find(name)
          get("catalogs/#{segment(name)}")
        end
      end
    end
  end
end
