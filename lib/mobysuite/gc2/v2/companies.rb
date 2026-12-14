module Mobysuite
  module GC2
    module V2
      class Companies < Resource
        def list
          get('companies')
        end

        def digital_signature(company_id)
          get("companies/#{id(company_id)}/digital-signature")
        end

        def update_digital_signature(company_id, changes)
          patch("companies/#{id(company_id)}/digital-signature", changes)
        end
      end
    end
  end
end
