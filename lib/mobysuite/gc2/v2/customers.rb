module Mobysuite
  module GC2
    module V2
      class Customers < Resource
        include Paginated

        def list(filters = {})
          get('customers', filters)
        end

        def find(customer_id)
          get("customers/#{id(customer_id)}")
        end

        def create(data)
          write('customers', data)
        end

        def update(customer_id, changes)
          patch("customers/#{id(customer_id)}", changes)
        end

        def anonymize(customer_id, data = {})
          write("customers/#{id(customer_id)}/anonymizations", data)
        end

        def financial_profiles(customer_id)
          get("customers/#{id(customer_id)}/financial-profiles")
        end

        def add_financial_profile(customer_id, data)
          write("customers/#{id(customer_id)}/financial-profiles", data)
        end

        def update_financial_profile(customer_id, profile_id, changes)
          patch("customers/#{id(customer_id)}/financial-profiles/#{id(profile_id)}", changes)
        end

        def delete_financial_profile(customer_id, profile_id)
          @transport.request(:delete, "customers/#{id(customer_id)}/financial-profiles/#{id(profile_id)}")
        end

        def timeline_entries(customer_id, filters = {})
          get("customers/#{id(customer_id)}/timeline-entries", filters)
        end

        def add_timeline_entry(customer_id, data)
          write("customers/#{id(customer_id)}/timeline-entries", data)
        end

        def terms_acceptances(customer_id)
          get("customers/#{id(customer_id)}/terms-acceptances")
        end

        def accept_terms(customer_id, data)
          write("customers/#{id(customer_id)}/terms-acceptances", data)
        end
      end
    end
  end
end
