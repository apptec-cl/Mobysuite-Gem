module Mobysuite
  module GC2
    module V2
      class Reservations < Resource
        def create(data)
          write('reservations', data)
        end
      end
    end
  end
end
