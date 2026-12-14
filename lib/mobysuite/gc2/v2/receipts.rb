module Mobysuite
  module GC2
    module V2
      class Receipts < Resource
        include Paginated

        def list(filters = {})
          get('receipts', filters)
        end

        def find(receipt_id)
          get("receipts/#{id(receipt_id)}")
        end

        def document(receipt_id)
          get("receipts/#{id(receipt_id)}/document")
        end
      end
    end
  end
end
