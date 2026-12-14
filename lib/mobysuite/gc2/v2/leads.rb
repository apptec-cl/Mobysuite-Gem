module Mobysuite
  module GC2
    module V2
      class Leads < Resource
        include Paginated

        def list(filters = {})
          get('leads', filters)
        end

        def find(lead_id)
          get("leads/#{id(lead_id)}")
        end

        def create(data)
          exactly_one!(data, :customer_id, :new_customer)
          write('leads', data)
        end

        def update(lead_id, changes)
          patch("leads/#{id(lead_id)}", changes)
        end

        def add_task(lead_id, data)
          write("leads/#{id(lead_id)}/tasks", data)
        end

        def rate_attention(lead_id, data)
          write("leads/#{id(lead_id)}/attention-ratings", data)
        end

        def boards(filters = {})
          get('lead-boards', filters)
        end

        def contact_channels(filters = {})
          get('contact-channels', filters)
        end
      end
    end
  end
end
