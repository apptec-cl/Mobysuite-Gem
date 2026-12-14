require 'mobysuite'

RSpec.describe 'GC2 v2 routes' do
  def self.route(verb, path, keyed: false, &call)
    it "#{verb.upcase} /#{path}" do
      stub_const('HTTParty', class_double('HTTParty'))
      url = "https://try-api.mobysuite.com/api/v2/integrations/#{path}"
      expect(HTTParty).to receive(verb).with(url, anything) do |_, options|
        expect(options[:headers]['Authorization']).to eq('Bearer external')
        expect(options[:headers].key?('Idempotency-Key')).to eq(keyed)
        double(code: 200, parsed_response: {}, headers: {})
      end
      expect(call.call(Mobysuite::GC2.v2('try', token: 'external'))[:response]).to be(true)
    end
  end

  route :get, 'projects' do |gc|
    gc.projects.list
  end

  route :get, 'projects/11' do |gc|
    gc.projects.find(11)
  end

  route :get, 'projects/11/asset-types' do |gc|
    gc.projects.asset_types(11)
  end

  route :get, 'projects/11/phases' do |gc|
    gc.projects.phases(11)
  end

  route :get, 'projects/11/uf-values' do |gc|
    gc.projects.uf_values(11)
  end

  route :get, 'assets' do |gc|
    gc.assets.list
  end

  route :get, 'assets/11' do |gc|
    gc.assets.find(11)
  end

  route :patch, 'assets/11' do |gc|
    gc.assets.update(11, is_locked: true)
  end

  route :patch, 'assets' do |gc|
    gc.assets.update_many(items: [{ id: 7, changes: { floor: 2 } }])
  end

  route :get, 'deals' do |gc|
    gc.deals.list
  end

  route :get, 'customers' do |gc|
    gc.customers.list
  end

  route :get, 'customers/11' do |gc|
    gc.customers.find(11)
  end

  route :post, 'customers', keyed: true do |gc|
    gc.customers.create(document_number: '1-9', first_name: 'Ana', last_name: 'Paz', email: 'ana@example.com', phone: '+56912345678')
  end

  route :patch, 'customers/11' do |gc|
    gc.customers.update(11, receive_offers: false)
  end

  route :post, 'customers/11/anonymizations', keyed: true do |gc|
    gc.customers.anonymize(11)
  end

  route :get, 'customers/11/financial-profiles' do |gc|
    gc.customers.financial_profiles(11)
  end

  route :post, 'customers/11/financial-profiles', keyed: true do |gc|
    gc.customers.add_financial_profile(11, kind: 'WEALTH', type: 'CASA', amount: 1)
  end

  route :patch, 'customers/11/financial-profiles/12' do |gc|
    gc.customers.update_financial_profile(11, 12, amount: 5)
  end

  route :delete, 'customers/11/financial-profiles/12' do |gc|
    gc.customers.delete_financial_profile(11, 12)
  end

  route :get, 'customers/11/timeline-entries' do |gc|
    gc.customers.timeline_entries(11)
  end

  route :post, 'customers/11/timeline-entries', keyed: true do |gc|
    gc.customers.add_timeline_entry(11, details: { event: 'visit' })
  end

  route :get, 'customers/11/terms-acceptances' do |gc|
    gc.customers.terms_acceptances(11)
  end

  route :post, 'customers/11/terms-acceptances', keyed: true do |gc|
    gc.customers.accept_terms(11, terms_ids: [1])
  end

  route :patch, 'timeline-entries/11' do |gc|
    gc.timeline_entries.update(11, is_hidden: true)
  end

  route :get, 'leads' do |gc|
    gc.leads.list
  end

  route :get, 'leads/11' do |gc|
    gc.leads.find(11)
  end

  route :post, 'leads', keyed: true do |gc|
    gc.leads.create(project_id: 1, customer_id: 2)
  end

  route :patch, 'leads/11' do |gc|
    gc.leads.update(11, column: 'Visit')
  end

  route :post, 'leads/11/tasks', keyed: true do |gc|
    gc.leads.add_task(11, type: 'NOTE', note: 'Test')
  end

  route :post, 'leads/11/attention-ratings', keyed: true do |gc|
    gc.leads.rate_attention(11, channel: 'CALL', rating: 'GOOD')
  end

  route :get, 'lead-boards' do |gc|
    gc.leads.boards
  end

  route :get, 'contact-channels' do |gc|
    gc.leads.contact_channels
  end

  route :get, 'quotes' do |gc|
    gc.quotes.list
  end

  route :get, 'quotes/11' do |gc|
    gc.quotes.find(11)
  end

  route :post, 'quotes', keyed: true do |gc|
    gc.quotes.create(project_id: 1, customer_id: 2, asset_ids: [3])
  end

  route :get, 'quotes/11/document' do |gc|
    gc.quotes.document(11)
  end

  route :get, 'quotes/11/reservation-eligibility' do |gc|
    gc.quotes.reservation_eligibility(11)
  end

  route :post, 'web-leads', keyed: true do |gc|
    gc.web_leads.create(project_id: 1, customer: { first_name: 'Ana' })
  end

  route :post, 'web-quotes', keyed: true do |gc|
    gc.web_quotes.create(project_id: 1, customer: { first_name: 'Ana' }, assets: [{ id: 2 }])
  end

  route :post, 'reservations', keyed: true do |gc|
    gc.reservations.create(quote_id: 1, authorization_code: 'a', card_installments: 1, interest_free_card_installments: 0)
  end

  route :get, 'contracts' do |gc|
    gc.contracts.list
  end

  route :get, 'contracts/11' do |gc|
    gc.contracts.find(11)
  end

  route :patch, 'contracts/11' do |gc|
    gc.contracts.update(11, sales_agent_id: 1)
  end

  route :get, 'contracts/11/document' do |gc|
    gc.contracts.document(11)
  end

  route :get, 'contracts/11/purchase-agreement' do |gc|
    gc.contracts.purchase_agreement(11)
  end

  route :post, 'contracts/11/purchase-agreement', keyed: true do |gc|
    gc.contracts.submit_purchase_agreement(11)
  end

  route :post, 'contracts/11/purchase-agreement/approvals', keyed: true do |gc|
    gc.contracts.approve_purchase_agreement(11)
  end

  route :post, 'contracts/11/purchase-agreement/rejections', keyed: true do |gc|
    gc.contracts.reject_purchase_agreement(11)
  end

  route :get, 'contracts/11/deed' do |gc|
    gc.contracts.deed(11)
  end

  route :post, 'contracts/11/deed', keyed: true do |gc|
    gc.contracts.create_deed(11, signed_on: '2026-01-01')
  end

  route :patch, 'contracts/11/deed/milestones/12', keyed: true do |gc|
    gc.contracts.update_deed_milestone(11, 12, completed_on: nil)
  end

  route :post, 'contracts/11/handover', keyed: true do |gc|
    gc.contracts.handover(11, handed_over_on: '2026-01-01')
  end

  route :post, 'contracts/11/reversals', keyed: true do |gc|
    gc.contracts.reverse(11, comment: 'Test')
  end

  route :post, 'contracts/11/automated-payment-details' do |gc|
    gc.contracts.automated_payment_details(11, payment_method: 'Fintoc')
  end

  route :get, 'payments' do |gc|
    gc.payments.list
  end

  route :get, 'payments/11' do |gc|
    gc.payments.find(11)
  end

  route :patch, 'payments/11' do |gc|
    gc.payments.update(11, is_locked: true)
  end

  route :post, 'payments/11/receipts', keyed: true do |gc|
    gc.payments.add_receipt(11, authorization_code: 'a', card_installments: 1, interest_free_card_installments: 0)
  end

  route :get, 'payments/11/reversals' do |gc|
    gc.payments.reversals(11)
  end

  route :post, 'payments/11/reversals', keyed: true do |gc|
    gc.payments.reverse(11, comment: 'Test')
  end

  route :get, 'receipts' do |gc|
    gc.receipts.list
  end

  route :get, 'receipts/11' do |gc|
    gc.receipts.find(11)
  end

  route :get, 'receipts/11/document' do |gc|
    gc.receipts.document(11)
  end

  route :post, 'reports', keyed: true do |gc|
    gc.reports.create(type: 'MASTER_PRODUCTS', project_id: 1)
  end

  route :get, 'reports/abc-123' do |gc|
    gc.reports.find('abc-123')
  end

  route :post, 'mortgage-simulations' do |gc|
    gc.simulations.mortgage(loan_amount: 1, annual_rate: 4, years: 20, uf_value: 1, down_payment_installments: 1, down_payment_installments_amount: 1)
  end

  route :post, 'payment-plan-simulations' do |gc|
    gc.simulations.payment_plan(asset_ids: [3])
  end

  route :get, 'companies' do |gc|
    gc.companies.list
  end

  route :get, 'companies/11/digital-signature' do |gc|
    gc.companies.digital_signature(11)
  end

  route :patch, 'companies/11/digital-signature' do |gc|
    gc.companies.update_digital_signature(11, provider: 'NONE')
  end

  route :get, 'catalogs' do |gc|
    gc.catalogs.list
  end

  route :get, 'catalogs/banks' do |gc|
    gc.catalogs.find('banks')
  end

  route :get, 'terms-and-conditions' do |gc|
    gc.terms_and_conditions.list
  end

  route :get, 'terms-and-conditions/11' do |gc|
    gc.terms_and_conditions.find(11)
  end

  route :get, 'uf-values' do |gc|
    gc.uf_values.list
  end

  route :get, 'alert-documents' do |gc|
    gc.alert_documents.list
  end

  route :get, 'analytics/assets-by-status' do |gc|
    gc.analytics.assets_by_status
  end

  route :get, 'analytics/assignments' do |gc|
    gc.analytics.assignments
  end

  route :get, 'analytics/available-assets' do |gc|
    gc.analytics.available_assets
  end

  route :get, 'analytics/consolidated' do |gc|
    gc.analytics.consolidated
  end

  route :get, 'analytics/customer-profile' do |gc|
    gc.analytics.customer_profile
  end

  route :get, 'analytics/inventory' do |gc|
    gc.analytics.inventory
  end

  route :get, 'analytics/lead-activities' do |gc|
    gc.analytics.lead_activities
  end

  route :get, 'analytics/lead-entries' do |gc|
    gc.analytics.lead_entries
  end

  route :get, 'analytics/pep-ros-customers' do |gc|
    gc.analytics.pep_ros_customers
  end

  route :get, 'analytics/pipeline-by-executive' do |gc|
    gc.analytics.pipeline_by_executive
  end

  route :get, 'analytics/price-per-area' do |gc|
    gc.analytics.price_per_area
  end

  route :get, 'analytics/quote-conversion' do |gc|
    gc.analytics.quote_conversion
  end

  route :get, 'analytics/quotes-by-hour' do |gc|
    gc.analytics.quotes_by_hour
  end

  route :get, 'analytics/quotes-by-month' do |gc|
    gc.analytics.quotes_by_month
  end

  route :get, 'analytics/quotes-by-project' do |gc|
    gc.analytics.quotes_by_project
  end

  route :get, 'analytics/reversal-reasons' do |gc|
    gc.analytics.reversal_reasons
  end

  route :get, 'analytics/reversals-by-month' do |gc|
    gc.analytics.reversals_by_month
  end

  route :get, 'analytics/reversals-by-project' do |gc|
    gc.analytics.reversals_by_project
  end

  route :get, 'analytics/sales-executives/11/contracts' do |gc|
    gc.analytics.sales_executives_contracts(11)
  end

  route :get, 'analytics/sales-executives' do |gc|
    gc.analytics.sales_executives
  end

  route :get, 'analytics/sales-executives/top' do |gc|
    gc.analytics.sales_executives_top
  end

  route :get, 'analytics/sales-funnel' do |gc|
    gc.analytics.sales_funnel
  end

  route :get, 'analytics/sales-funnel/monthly' do |gc|
    gc.analytics.sales_funnel_monthly
  end

  route :get, 'analytics/sales-velocity' do |gc|
    gc.analytics.sales_velocity
  end

  route :get, 'analytics/sales-velocity/monthly' do |gc|
    gc.analytics.sales_velocity_monthly
  end

  route :get, 'analytics/task-tracking' do |gc|
    gc.analytics.task_tracking
  end

  route :get, 'analytics/utm-campaigns' do |gc|
    gc.analytics.utm_campaigns
  end

  route :get, 'analytics/utm-sources' do |gc|
    gc.analytics.utm_sources
  end

  route :get, 'analytics/web-activity/monthly' do |gc|
    gc.analytics.web_activity_monthly
  end
end
