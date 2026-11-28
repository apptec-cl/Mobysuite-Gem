require 'json'
require 'uri'

module Mobysuite
  module GC2
    class MetadataTimeline < AuthorizationGc2
      def initialize(domain, client_id = nil, client_secret = nil)
        super(domain, client_id, client_secret)
        @token = auth[:token]
      end

      def create(data)
        validate_identifier(data, :rut_customer)
        metadata = data[:metadata_timeline]
        raise ArgumentError, 'metadata_timeline is required' if metadata.nil?

        payload = {
          eventId: data[:event_id],
          rutCustomer: data[:rut_customer],
          projectId: data[:project_id],
          title: data[:title],
          subtitle: data[:subtitle],
          source: data[:source],
          hide: data[:hide],
          metadataTimelineDate: data[:metadata_timeline_date],
          metadataTimeline: metadata.is_a?(String) ? metadata : JSON.generate(metadata)
        }.reject { |_, value| value.nil? }

        set_sender('POST', 'integrations/metadata-timeline', payload)
      end

      def list(data = {})
        raise ArgumentError, 'event_id or customer_rut is required' if data[:event_id].nil? && data[:customer_rut].nil?

        params = {
          eventId: data[:event_id],
          customerRut: data[:customer_rut],
          sort: data[:sort]
        }.reject { |_, value| value.nil? }

        set_sender('GET', "integrations/metadata-timeline?#{URI.encode_www_form(params)}")
      end

      def change_visibility(data)
        raise ArgumentError, 'id is required' if data[:id].nil?
        unless data[:hidden] == true || data[:hidden] == false
          raise ArgumentError, 'hidden must be true or false'
        end

        payload = { hidden: data[:hidden] }
        payload[:userName] = data[:user_name] unless data[:user_name].nil?
        set_sender('PATCH', "integrations/metadata-timeline/#{URI.encode_www_form_component(data[:id])}", payload)
      end

      private

      def validate_identifier(data, customer_key)
        if data[:event_id].nil? == data[customer_key].nil?
          raise ArgumentError, "provide exactly one of event_id or #{customer_key}"
        end
      end
    end
  end
end
