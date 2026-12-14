require "mobysuite/gc2/v2/transport"
require "mobysuite/gc2/v2/resource"
require "mobysuite/gc2/v2/projects"
require "mobysuite/gc2/v2/assets"
require "mobysuite/gc2/v2/deals"
require "mobysuite/gc2/v2/customers"
require "mobysuite/gc2/v2/timeline_entries"
require "mobysuite/gc2/v2/leads"
require "mobysuite/gc2/v2/quotes"
require "mobysuite/gc2/v2/web_leads"
require "mobysuite/gc2/v2/web_quotes"
require "mobysuite/gc2/v2/reservations"
require "mobysuite/gc2/v2/contracts"
require "mobysuite/gc2/v2/payments"
require "mobysuite/gc2/v2/receipts"
require "mobysuite/gc2/v2/reports"
require "mobysuite/gc2/v2/simulations"
require "mobysuite/gc2/v2/companies"
require "mobysuite/gc2/v2/catalogs"
require "mobysuite/gc2/v2/terms_and_conditions"
require "mobysuite/gc2/v2/uf_values"
require "mobysuite/gc2/v2/alert_documents"
require "mobysuite/gc2/v2/analytics"
require "mobysuite/gc2/v2/client"

module Mobysuite
  module GC2
    def self.v2(domain, client_id = nil, client_secret = nil, token: nil)
      V2::Client.new(domain, client_id, client_secret, token: token)
    end
  end
end
