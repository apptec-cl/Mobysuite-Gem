module Mobysuite
  module GC2
    module V2
      class Client
        RESOURCES = {
          projects: Projects,
          assets: Assets,
          deals: Deals,
          customers: Customers,
          timeline_entries: TimelineEntries,
          leads: Leads,
          quotes: Quotes,
          web_leads: WebLeads,
          web_quotes: WebQuotes,
          reservations: Reservations,
          contracts: Contracts,
          payments: Payments,
          receipts: Receipts,
          reports: Reports,
          simulations: Simulations,
          companies: Companies,
          catalogs: Catalogs,
          terms_and_conditions: TermsAndConditions,
          uf_values: UfValues,
          alert_documents: AlertDocuments,
          analytics: Analytics
        }.freeze

        def initialize(domain, client_id = nil, client_secret = nil, token: nil)
          @transport = Transport.new(domain, client_id, client_secret, token)
        end

        RESOURCES.each do |name, resource|
          define_method(name) do
            resource.new(@transport)
          end
        end
      end
    end
  end
end
