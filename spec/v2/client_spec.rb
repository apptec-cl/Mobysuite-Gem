require 'mobysuite'

RSpec.describe Mobysuite::GC2::V2::Client do
  let(:host) { 'https://try-api.mobysuite.com' }
  let(:base) { "#{host}/api/v2/integrations" }
  let(:client) { Mobysuite::GC2.v2('try', 'app', 'secret') }
  let(:gc) { described_class.new('try', token: 'external') }

  def http(code, body = nil, headers = {})
    double(code: code, parsed_response: body, headers: headers)
  end

  def page(number, data)
    http(200, 'data' => data, 'page' => {
      'number' => number, 'size' => 1, 'totalElements' => 2, 'totalPages' => 2
    })
  end

  before do
    stub_const('HTTParty', class_double('HTTParty'))
    allow(ENV).to receive(:[]).and_call_original
    %w[MOBYSUITE_GC2_CLIENT_ID MOBYSUITE_GC2_CLIENT_SECRET].each do |key|
      allow(ENV).to receive(:[]).with(key).and_return(nil)
    end
  end

  it 'shares one lazily acquired OAuth token across resources and keeps v1 available' do
    expect(client).to be_a(described_class)
    expect(Mobysuite::GC2::Client).not_to eq(described_class)
    expect(AuthorizationGc2::NAMESPACE).to eq('v1/api')
    expect(HTTParty).to receive(:post).once.with("#{host}/oauth/token", hash_including(
      verify: true, follow_redirects: false,
      headers: { 'Content-Type' => 'application/x-www-form-urlencoded' },
      body: { client_id: 'app', client_secret: 'secret', grant_type: 'client_credentials' }
    )).and_return(http(200, 'accessToken' => 'first'))
    expect(HTTParty).to receive(:get).twice.with(anything, hash_including(
      verify: true, headers: hash_including('Authorization' => 'Bearer first')
    )).and_return(http(200, 'id' => 3))
    expect(client.projects.find(3)).to eq(response: true, response_code: 200, body: { 'id' => 3 })
    client.assets.find(5)
    expect(client.inspect).not_to match(/secret|first/)
  end

  it 'prefers the configured credentials and stops when OAuth fails' do
    allow(ENV).to receive(:[]).with('MOBYSUITE_GC2_CLIENT_ID').and_return('configured')
    expect(HTTParty).to receive(:post).with("#{host}/oauth/token", hash_including(
      body: hash_including(client_id: 'configured')
    )).and_return(http(401, 'error' => 'invalid_client'))
    expect(client.projects.list).to include(response: false, response_code: 401, body: nil)
  end

  it 'rejects missing credentials, invalid tenants and invalid path segments locally' do
    expect { described_class.new('try').projects.list }.to raise_error(ArgumentError)
    expect { Mobysuite::GC2.v2('try.example.org/') }.to raise_error(ArgumentError)
    expect { gc.projects.find('../assets') }.to raise_error(ArgumentError)
    expect { gc.catalogs.find('a?b') }.to raise_error(ArgumentError)
    expect { gc.assets.update(5, {}) }.to raise_error(ArgumentError)
    expect { gc.assets.update_many(items: Array.new(201)) }.to raise_error(ArgumentError)
    expect { gc.quotes.create(idempotency_key: "a\nb") }.to raise_error(ArgumentError)
  end

  it 'renews once on a 401 and stops after the second 401' do
    expect(HTTParty).to receive(:post).twice.and_return(
      http(200, 'access_token' => 'one'), http(200, 'access_token' => 'two')
    )
    %w[one two].each do |token|
      expect(HTTParty).to receive(:get).with("#{base}/projects", hash_including(
        headers: hash_including('Authorization' => "Bearer #{token}")
      )).ordered.and_return(http(401))
    end
    expect(client.projects.list).to include(response: false, response_code: 401)
  end

  it 'rejects ambiguous customer and asset identifiers before sending' do
    expect { gc.leads.create(project_id: 1) }.to raise_error(ArgumentError)
    expect { gc.leads.create(customer_id: 5, new_customer: {}) }.to raise_error(ArgumentError)
    expect { gc.assets.update_many(items: [{ 'id' => 1, 'erpId' => 'A' }]) }.to raise_error(ArgumentError)
  end

  it 'sends only the idempotency header for an approval with no body' do
    expect(HTTParty).to receive(:post).with("#{base}/contracts/1/purchase-agreement/approvals",
      hash_not_including(:body)).and_return(http(201))
    gc.contracts.approve_purchase_agreement(1, idempotency_key: 'approval-1')
  end

  it 'does not switch identities on an external token failure' do
    expect(HTTParty).to receive(:get).once.and_return(http(401))
    expect(gc.customers.list).to include(response: false, response_code: 401)
  end

  it 'does not replay a write without an idempotency key' do
    expect(HTTParty).to receive(:post).once.and_return(http(200, 'accessToken' => 'one'))
    expect(HTTParty).to receive(:patch).once.and_return(http(401))
    expect(client.assets.update(5, is_locked: true)).to include(response: false, response_code: 401)
  end

  it 'keeps the generated key and request body when retrying a creation' do
    expect(HTTParty).to receive(:post).with("#{host}/oauth/token", anything).twice.and_return(
      http(200, 'accessToken' => 'one'), http(200, 'accessToken' => 'two')
    )
    keys = []
    expect(HTTParty).to receive(:post).with("#{base}/leads", anything).twice do |_, options|
      keys << options[:headers]['Idempotency-Key']
      expect(JSON.parse(options[:body])).to eq('projectId' => 1, 'newCustomer' => { 'firstName' => 'Ana' })
      keys.size == 1 ? http(401) : http(201, { 'id' => 10 }, 'idempotency-replayed' => 'true')
    end
    result = client.leads.create(project_id: 1, new_customer: { first_name: 'Ana' })
    expect(result).to include(response: true, replayed: true, response_code: 201)
    expect(keys.uniq.size).to eq(1)
    expect(keys.first).to match(/\A[0-9a-f-]{36}\z/)
  end

  it 'supports explicit keys and asynchronous responses without changing the input' do
    input = { idempotency_key: 'job-1', type: 'MASTER_PRODUCTS', project_id: 2 }.freeze
    expect(HTTParty).to receive(:post).with("#{base}/reports", hash_including(
      headers: hash_including('Idempotency-Key' => 'job-1'),
      body: JSON.generate(type: 'MASTER_PRODUCTS', projectId: 2)
    )).and_return(http(202, { 'id' => 'a' }, 'location' => '/reports/a'))
    expect(gc.reports.create(input)).to include(response: true, response_code: 202, location: '/reports/a')
  end

  it 'encodes filters in the URL without a body, skipping nil but keeping false and zero' do
    input = { project_id: 2, is_primary: false, floor_plan: 'A + B', page: 0, phase: nil }.freeze
    expect(HTTParty).to receive(:get).with(
      "#{base}/assets?projectId=2&isPrimary=false&floorPlan=A+%2B+B&page=0", hash_not_including(:body)
    ).and_return(page(0, [{ 'assetType' => 'CASA' }]))
    expect(gc.assets.list(input)).to eq(response: true, response_code: 200, body: [{ 'assetType' => 'CASA' }],
                                       page: { number: 0, size: 1, total_elements: 2, total_pages: 2 })
  end

  it 'repeats query keys for analytics filters' do
    expect(HTTParty).to receive(:get).with("#{base}/analytics/sales-funnel?projectId=1&projectId=2", anything)
      .and_return(http(200, 'data' => [1], 'summary' => 1))
    expect(gc.analytics.sales_funnel(project_id: [1, 2])[:body]).to eq('data' => [1], 'summary' => 1)
  end

  it 'traverses all pages lazily, retaining filters' do
    items = gc.assets.each(project_id: 1, size: 1)
    2.times do |n|
      expect(HTTParty).to receive(:get).with("#{base}/assets?projectId=1&size=1&page=#{n}", anything)
        .ordered.and_return(page(n, [{ 'id' => n }]))
    end
    expect(items.to_a).to eq([{ 'id' => 0 }, { 'id' => 1 }])
  end

  it 'signals a partial result if a page fails' do
    allow(HTTParty).to receive(:get).and_return(page(0, [1]), http(403))
    expect { gc.projects.each.to_a }.to raise_error(Mobysuite::GC2::V2::PaginationError) do |error|
      expect(error.result[:response_code]).to eq(403)
    end
  end

  it 'preserves nulls for merge patch and maps nested array keys' do
    expect(HTTParty).to receive(:patch).with("#{base}/assets", hash_including(
      body: JSON.generate(items: [{ erpId: 'a', changes: { floorPlan: nil, isLocked: false, areas: { usableArea: 0 } } }])
    )).and_return(http(200))
    gc.assets.update_many(items: [{ erp_id: 'a', changes: { floor_plan: nil, is_locked: false, areas: { usable_area: 0 } } }])
  end

  it 'keeps arbitrary timeline details intact' do
    expect(HTTParty).to receive(:post).with("#{base}/customers/1/timeline-entries", hash_including(
      body: JSON.generate(isHidden: false, details: { custom_field: 'value' })
    )).and_return(http(201))
    gc.customers.add_timeline_entry(1, is_hidden: false, details: { custom_field: 'value' })
  end

  it 'returns a successful empty response on deletion' do
    expect(HTTParty).to receive(:delete).with("#{base}/customers/2/financial-profiles/7", hash_not_including(:body))
      .and_return(http(204))
    expect(gc.customers.delete_financial_profile(2, 7)).to eq(response: true, response_code: 204, body: nil)
  end

  it 'retains RFC 9457 details on errors' do
    problem = { 'traceId' => 'a', 'status' => 422, 'detail' => 'Invalid value' }
    expect(HTTParty).to receive(:patch).and_return(
      http(422, problem.to_json, 'content-type' => 'application/problem+json')
    )
    expect(gc.customers.update(7, first_name: nil)).to eq(response: false, response_code: 422, body: problem)
  end
end
