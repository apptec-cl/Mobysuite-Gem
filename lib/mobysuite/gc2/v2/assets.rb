module Mobysuite
  module GC2
    module V2
      class Assets < Resource
        include Paginated

        def list(filters = {})
          get('assets', filters)
        end

        def find(asset_id)
          get("assets/#{id(asset_id)}")
        end

        def update(asset_id, changes)
          patch("assets/#{id(asset_id)}", changes)
        end

        def update_many(changes)
          raise ArgumentError, 'Expected a hash' unless changes.is_a?(Hash)
          items = changes[:items] || changes['items']
          unless items.is_a?(Array) && items.size.between?(1, 200)
            raise ArgumentError, 'Expected 1 to 200 assets'
          end
          items.each { |item| exactly_one!(item, :id, :erp_id) }
          patch('assets', changes)
        end
      end
    end
  end
end
