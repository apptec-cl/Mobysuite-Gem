module Mobysuite
  module GC2
    module V2
      class Simulations < Resource
        def mortgage(data)
          @transport.request(:post, 'mortgage-simulations', body: data)
        end

        def payment_plan(data)
          @transport.request(:post, 'payment-plan-simulations', body: data)
        end
      end
    end
  end
end
