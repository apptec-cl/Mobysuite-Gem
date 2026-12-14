module Mobysuite
  module GC2
    module V2
      class Quotes < Resource
        include Paginated

        def list(filters = {})
          get('quotes', filters)
        end

        def find(quote_id)
          get("quotes/#{id(quote_id)}")
        end

        def create(data)
          write('quotes', data)
        end

        def document(quote_id)
          get("quotes/#{id(quote_id)}/document")
        end

        def reservation_eligibility(quote_id)
          get("quotes/#{id(quote_id)}/reservation-eligibility")
        end
      end
    end
  end
end
