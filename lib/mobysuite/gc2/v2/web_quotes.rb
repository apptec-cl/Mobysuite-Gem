module Mobysuite
  module GC2
    module V2
      class WebQuotes < Resource
        def create(data)
          write('web-quotes', data)
        end
      end
    end
  end
end
