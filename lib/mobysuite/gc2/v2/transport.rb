require 'httparty'
require 'json'
require 'securerandom'
require 'uri'

module Mobysuite
  module GC2
    module V2
      class Transport
        HTTP_OPTIONS = { verify: true, follow_redirects: false, timeout: 30 }.freeze
        # These values belong to the caller, including the spelling of their keys.
        FREE_FORM = %w[details metadata timelineMetadata].freeze

        def initialize(domain, client_id, client_secret, token)
          unless domain.to_s.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/i) && domain.to_s.bytesize <= 59
            raise ArgumentError, 'Expected a Mobysuite subdomain'
          end

          @host = "https://#{domain}-api.mobysuite.com"
          @client_id = ENV['MOBYSUITE_GC2_CLIENT_ID'] || client_id
          @client_secret = ENV['MOBYSUITE_GC2_CLIENT_SECRET'] || client_secret
          @external_token = !token.nil?
          @token = token
          @lock = Mutex.new
        end

        def inspect
          "#<#{self.class} #{@host}>"
        end

        def request(method, path, query: {}, body: nil, idempotency_key: nil)
          url = "#{@host}/api/v2/integrations/#{path}"
          params = api_keys(query.compact)
          url += "?#{URI.encode_www_form(params)}" unless params.empty?
          headers = { 'Accept' => 'application/json, application/problem+json' }
          if idempotency_key
            unless idempotency_key.is_a?(String) && !idempotency_key.strip.empty? &&
                   idempotency_key.size <= 255 && !idempotency_key.match?(/[\r\n]/)
              raise ArgumentError, 'Invalid Idempotency-Key'
            end
            headers['Idempotency-Key'] = idempotency_key
          end
          options = HTTP_OPTIONS.dup
          if body
            headers['Content-Type'] = 'application/json'
            options[:body] = JSON.generate(api_keys(body))
          end

          2.times do |attempt|
            token = access_token
            return token if token.is_a?(Hash)

            authorized = headers.merge('Authorization' => "Bearer #{token}")
            response = HTTParty.public_send(method, url, options.merge(headers: authorized))
            if response.code == 401 && !@external_token
              @lock.synchronize { @token = nil if @token == token }
              next if attempt.zero? && (method == :get || idempotency_key)
            end
            return normalize(response)
          end
        end

        private

        def access_token
          @lock.synchronize do
            return @token if @token.is_a?(String) && !@token.strip.empty?
            if @external_token || @client_id.to_s.empty? || @client_secret.to_s.empty?
              raise ArgumentError, 'Provide OAuth credentials or a non-empty bearer token'
            end

            form = { client_id: @client_id, client_secret: @client_secret, grant_type: 'client_credentials' }
            response = HTTParty.post("#{@host}/oauth/token", HTTP_OPTIONS.merge(
              headers: { 'Content-Type' => 'application/x-www-form-urlencoded' }, body: form
            ))
            data = response.parsed_response
            token = data['accessToken'] || data['access_token'] if data.is_a?(Hash)
            unless response.code.between?(200, 299) && token.is_a?(String) && !token.strip.empty?
              return { response: false, response_code: response.code, body: nil, msg: 'OAuth authentication failed' }
            end
            @token = token
          end
        end

        def api_keys(value)
          case value
          when Array
            value.map { |item| api_keys(item) }
          when Hash
            value.each_with_object({}) do |(key, item), result|
              name = key.to_s.gsub(/_([a-z])/) { Regexp.last_match(1).upcase }
              result[name] = FREE_FORM.include?(name) ? item : api_keys(item)
            end
          else
            value
          end
        end

        def normalize(response)
          body = response.parsed_response
          # HTTParty can return RFC 9457 problem documents as plain strings.
          if body.is_a?(String) && response.headers['content-type'].to_s.include?('application/problem+json')
            body = JSON.parse(body)
          end
          result = { response: response.code.between?(200, 299), response_code: response.code, body: body }
          if result[:response] && body.is_a?(Hash) && body.key?('data')
            if body['page'].is_a?(Hash)
              page = body['page']
              result[:page] = { number: page['number'], size: page['size'],
                                total_elements: page['totalElements'], total_pages: page['totalPages'] }
              result[:body] = body['data']
            elsif body.size == 1
              result[:body] = body['data']
            end
          end
          result[:replayed] = true if response.headers['idempotency-replayed'] == 'true'
          result[:location] = response.headers['location'] if response.headers['location']
          result
        end
      end
    end
  end
end
