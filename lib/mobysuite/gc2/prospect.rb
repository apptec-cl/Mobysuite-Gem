require 'uri'

module Mobysuite
  module GC2
    class Prospect < AuthorizationGc2
      
      def initialize domain, client_id = nil, client_secret = nil
        super(domain, client_id, client_secret)
        @token = auth[:token]
      end

      def badge data
        payload = {
            "module":   data[:module],
            "value":    data[:value],
            "message":  data[:message],
            "chatbot":  data[:chatbot],
            "phone_id": data[:phone_id],
          }
        payload[:projectId] = data[:project_id] unless data[:project_id].nil?
        payload[:phone_id] = data[:phone_id] unless data[:phone_id].nil?
        payload[:chatb_id] = data[:chatb_id] unless data[:chatb_id].nil?
        payload[:assetId] = data[:asset_id] unless data[:asset_id].nil?
        
        set_sender("POST", "integrations/badge", payload)
      end
      def chatbot data
        payload = {
          "phone":    data[:phone],
          "chatbot":  data[:chatbot]
        }
        payload[:projectId] = data[:project_id] unless data[:project_id].nil?
        set_sender("POST", "integrations/chatbot", payload)
      end
            

      def search(data = {})
        params = { page: data[:page] || 0, size: data[:size] || 0, sort: data[:sort] }
          .reject { |_, value| value.nil? }
        set_sender("GET", "integrations/prospects/search?#{URI.encode_www_form(params)}")
      end

      def move_column(data)
        if data[:phone].nil? || data[:board_column].nil?
          raise ArgumentError, 'phone and board_column are required'
        end

        payload = { phone: data[:phone], boardColumn: data[:board_column] }
        payload[:subStatus] = data[:sub_status] unless data[:sub_status].nil?
        payload[:rating] = data[:rating] unless data[:rating].nil?
        set_sender("POST", "integrations/prospect/entry-edition", payload)
      end

      def create data
        payload = {
            "dni": (data[:dni].nil? ? false : data[:dni]),
            "rut": data[:rut],
            "fName": data[:fName],
            "lName": data[:lName],
            "bussinesNameType": data[:bussines_name_type],
            "email": data[:email],
            "phone": data[:phone],
            "rangoRenta": data[:rango_renta],
            "informationMedium": data[:information_medium],
            "observation": data[:observation],
            "source": (data[:source].nil? ? "CENTRALIZADOR" : data[:source]),
            "cip": (data[:cip].nil? ? nil : data[:cip]),
            "utm_source": (data[:utm_source].nil? ? nil : data[:utm_source]),
            "utm_campaign": (data[:utm_campaign].nil? ? nil : data[:utm_campaign]),
            "utm_medium": (data[:utm_medium].nil? ? nil : data[:utm_medium]),
            "utm_term": (data[:utm_term].nil? ? nil : data[:utm_term]),
            "utm_content": (data[:utm_content].nil? ? nil : data[:utm_content]),
            "isSync": data[:isSync].nil? ? false : data[:isSync],
        }
        payload[:tipoComprador] = data[:tipo_comprador] unless data[:tipo_comprador].nil?
        payload[:metadata] = data[:metadata] unless data[:metadata].nil?
        payload[:metadataTimeline] = data[:metadata_timeline] unless data[:metadata_timeline].nil?
        payload[:boardColumn] = data[:board_column] unless data[:board_column].nil?
        payload[:userId] = data[:user_id] unless data[:user_id].nil?
        {
          comuna: :comuna,
          phone_alt: :phoneAlt,
          birthday: :birthday,
          email_owner: :emailOwner,
          contact_type: :contactType,
          tracker: :tracker,
          board: :board,
          substate: :substate,
          capacidad_ahorro_mensual: :capacidadAhorroMensual,
          rating: :rating,
          renta_real_codeudor: :rentaRealCodeudor,
          renta_real: :rentaReal,
          accept_terms_and_conditions: :acceptTermsAndContions
        }.each do |input_key, api_key|
          payload[api_key] = data[input_key] unless data[input_key].nil?
        end
        if data[:project_name].nil?
          payload[:project_id]  = data[:project_id]
        else
          payload[:projectName] = data[:project_name]
        end
        set_sender("POST", "integrations/customers", payload)
      end

    end
  end
end
