require 'mobysuite'

RSpec.describe AuthorizationGc2 do
  subject(:authorization) do
    described_class.new("try", "client-id", "protected-secret")
  end

  describe '#client_secret' do
    it 'does not expose the client secret publicly' do
      expect(authorization).not_to respond_to(:client_secret)
      expect { authorization.client_secret }.to raise_error(
        NoMethodError,
        /protected method [`']client_secret'/
      )
    end

    it 'does not allow the client secret to be changed publicly' do
      expect { authorization.client_secret = "new-secret" }.to raise_error(
        NoMethodError,
        /protected method [`']client_secret='/
      )
    end
  end

  describe 'PATCH transport' do
    [200, 400, 404].each do |status|
      it "sends JSON with authentication and normalizes HTTP #{status}" do
        authorization.token = 'test-token'
        body = { 'hidden' => false }
        response = double(code: status, parsed_response: body)
        expect(HTTParty).to receive(:patch).with(
          'https://try-api.mobysuite.com/v1/api/integrations/metadata-timeline/99',
          body: { hidden: false }.to_json,
          headers: { Authorization: 'Bearer test-token', 'Content-Type': 'application/json' },
          verify: false
        ).and_return(response)

        result = authorization.set_sender('PATCH', 'integrations/metadata-timeline/99', hidden: false)
        expect(result[:response]).to eq(status == 200)
        expect(result[:body]).to eq(body)
        expect(result[:response_code]).to eq(status) unless status == 200
      end
    end
  end
end
