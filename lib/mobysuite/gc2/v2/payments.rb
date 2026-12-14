module Mobysuite
  module GC2
    module V2
      class Payments < Resource
        include Paginated

        def list(filters = {})
          get('payments', filters)
        end

        def find(payment_id)
          get("payments/#{id(payment_id)}")
        end

        def update(payment_id, changes)
          patch("payments/#{id(payment_id)}", changes)
        end

        def add_receipt(payment_id, data)
          write("payments/#{id(payment_id)}/receipts", data)
        end

        def reversals(payment_id)
          get("payments/#{id(payment_id)}/reversals")
        end

        def reverse(payment_id, data)
          write("payments/#{id(payment_id)}/reversals", data)
        end
      end
    end
  end
end
