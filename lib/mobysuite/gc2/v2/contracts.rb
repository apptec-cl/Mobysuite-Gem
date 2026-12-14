module Mobysuite
  module GC2
    module V2
      class Contracts < Resource
        include Paginated

        def list(filters = {})
          get('contracts', filters)
        end

        def find(contract_id)
          get("contracts/#{id(contract_id)}")
        end

        def update(contract_id, changes)
          patch("contracts/#{id(contract_id)}", changes)
        end

        def document(contract_id)
          get("contracts/#{id(contract_id)}/document")
        end

        def purchase_agreement(contract_id)
          get("contracts/#{id(contract_id)}/purchase-agreement")
        end

        def submit_purchase_agreement(contract_id, data = {})
          write("contracts/#{id(contract_id)}/purchase-agreement", data)
        end

        def approve_purchase_agreement(contract_id, data = {})
          write("contracts/#{id(contract_id)}/purchase-agreement/approvals", data, body: false)
        end

        def reject_purchase_agreement(contract_id, data = {})
          write("contracts/#{id(contract_id)}/purchase-agreement/rejections", data, body: false)
        end

        def deed(contract_id)
          get("contracts/#{id(contract_id)}/deed")
        end

        def create_deed(contract_id, data)
          write("contracts/#{id(contract_id)}/deed", data)
        end

        def update_deed_milestone(contract_id, milestone_id, data)
          write("contracts/#{id(contract_id)}/deed/milestones/#{id(milestone_id)}", data, :patch)
        end

        def handover(contract_id, data)
          write("contracts/#{id(contract_id)}/handover", data)
        end

        def reverse(contract_id, data)
          write("contracts/#{id(contract_id)}/reversals", data)
        end

        def automated_payment_details(contract_id, data)
          @transport.request(:post, "contracts/#{id(contract_id)}/automated-payment-details", body: data)
        end
      end
    end
  end
end
