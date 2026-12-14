module Mobysuite
  module GC2
    module V2
      class Resource
        def initialize(transport)
          @transport = transport
        end

        private

        def id(value)
          raise ArgumentError, 'Expected a positive numeric ID' unless value.to_s.match?(/\A[1-9]\d*\z/)
          value.to_s
        end

        def segment(value)
          raise ArgumentError, 'Invalid path segment' unless value.to_s.match?(/\A[a-zA-Z0-9_-]+\z/)
          value.to_s
        end

        def get(path, filters = {})
          @transport.request(:get, path, query: filters)
        end

        def patch(path, changes)
          raise ArgumentError, 'Expected changes' unless changes.is_a?(Hash) && !changes.empty?
          @transport.request(:patch, path, body: changes)
        end

        def exactly_one!(data, *keys)
          if data.is_a?(Hash)
            names = data.reject { |_, value| value.nil? }.keys.map { |key| key.to_s.delete('_').downcase }
            return if keys.count { |key| names.include?(key.to_s.delete('_').downcase) } == 1
          end
          raise ArgumentError, "Expected exactly one of #{keys.join(', ')}"
        end

        # Keep the same key across retries of a single operation, even after a 401.
        def write(path, attributes, method = :post, body: true)
          raise ArgumentError, 'Expected a hash' unless attributes.is_a?(Hash)
          fields = attributes.dup
          key = fields.delete(:idempotency_key) || fields.delete('idempotency_key') || SecureRandom.uuid
          raise ArgumentError, 'Only idempotency_key is accepted' unless body || fields.empty?
          @transport.request(method, path, body: body ? fields : nil, idempotency_key: key)
        end
      end

      class PaginationError < StandardError
        attr_reader :result

        def initialize(result)
          @result = result
          super("Could not read page (HTTP #{result[:response_code]})")
        end
      end

      module Paginated
        def each(filters = {})
          return enum_for(:each, filters) unless block_given?

          params = filters.dup
          number = Integer(params.delete(:page) || params.delete('page') || 0)
          loop do
            result = list(params.merge(page: number))
            page = result[:page]
            unless result[:response] && result[:body].is_a?(Array) && page &&
                   page[:number] == number && page[:total_pages].is_a?(Integer)
              raise PaginationError, result
            end

            result[:body].each { |item| yield item }
            number += 1
            break if number >= page[:total_pages]
          end
        end
      end
    end
  end
end
