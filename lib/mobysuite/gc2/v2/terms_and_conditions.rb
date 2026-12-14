module Mobysuite
  module GC2
    module V2
      class TermsAndConditions < Resource
        def list(filters = {})
          get('terms-and-conditions', filters)
        end

        def find(terms_id)
          get("terms-and-conditions/#{id(terms_id)}")
        end
      end
    end
  end
end
