require 'uri'

module Mobysuite
  module GC2
    class Client < AuthorizationGc2
      
      # Snake case aliases for the customer update payload, including nested contact events.
      EDIT_FIELDS = {
        razon_social: :razonSocial,
        tipo_razon_social: :tipoRazonSocial,
        telefono_uno: :telefonoUno,
        telefono_dos: :telefonoDos,
        telefono_conyugue_uno: :telefonoConyugueUno,
        recibir_novedades: :recibirNovedades,
        fecha_nacimiento: :fechaNacimiento,
        estado_civil: :estadoCivil,
        regimen_patrimonial: :regimenPatrimonial,
        rango_edad: :rangoEdad,
        grupo_familiar: :grupoFamiliar,
        actividad_cargo: :actividadCargo,
        independiente_tipo_cargo: :independienteTipoCargo,
        rut_empleador: :rutEmpleador,
        empresa_administradora: :empresaAdministradora,
        direccion_laboral: :direccionLaboral,
        comuna_laboral: :comunaLaboral,
        region_laboral: :regionLaboral,
        ciudad_laboral: :ciudadLaboral,
        casa_estudios: :casaEstudios,
        fecha_laboral_ingreso: :fechaLaboralIngreso,
        fecha_laboral_salida: :fechaLaboralSalida,
        rango_renta: :rangoRenta,
        renta_real: :rentaReal,
        renta_real_codeudor: :rentaRealCodeudor,
        ingresos_arriendo: :ingresosArriendo,
        capacidad_ahorro_mensual: :capacidadAhorroMensual,
        numero_propiedades: :numeroPropiedades,
        numero_propiedades_dfl2: :numeroPropiedadesDFL2,
        destino_compra: :destinoCompra,
        tipo_comprador: :tipoComprador,
        conyugue_nombre: :conyugueNombre,
        conyugue_apellido: :conyugueApellido,
        conyugue_rut: :conyugueRut,
        conyugue_id: :conyugueId,
        proyecto_id: :proyectoId,
        empresa_id: :empresaId,
        pep_pacto_actuacion_conjunta: :pepPactoActuacionConjunta,
        pep_pariente_segundo_grado: :pepParienteSegundoGrado,
        proyecto_pep: :proyectoPep,
        ciudad_pep: :ciudadPep,
        estado_formulario_pep: :estadoFormularioPEP,
        fecha_declaracion: :fechaDeclaracion,
        nombre_representante_legal: :nombreRepresentanteLegal,
        apellido_representante_legal: :apellidoRepresentanteLegal,
        rut_representante_legal: :rutRepresentanteLegal,
        email_rep_legal: :emailRepLegal,
        profesion_representante_legal: :profesionRepresentanteLegal,
        nacionalidad_representante_legal: :nacionalidadRepresentanteLegal,
        estado_civil_representante_legal: :estadoCivilRepresentanteLegal,
        personeria_representante_legal: :personeriaRepresentanteLegal,
        direccion_representante_legal: :direccionRepresentanteLegal,
        comuna_representante_legal: :comunaRepresentanteLegal,
        region_representante_legal: :regionRepresentanteLegal,
        ciudad_representante_legal: :ciudadRepresentanteLegal,
        pais_representante_legal: :paisRepresentanteLegal,
        misma_direccion_persona_juridica_representante_legal: :mismaDireccionPersonaJuridicaRepresentanteLegal,
        nombre_representante_legal_dos: :nombreRepresentanteLegalDos,
        apellido_representante_legal_dos: :apellidoRepresentanteLegalDos,
        rut_representante_legal_dos: :rutRepresentanteLegalDos,
        email_rep_legal_dos: :emailRepLegalDos,
        profesion_representante_legal_dos: :profesionRepresentanteLegalDos,
        nacionalidad_representante_legal_dos: :nacionalidadRepresentanteLegalDos,
        estado_civil_representante_legal_dos: :estadoCivilRepresentanteLegalDos,
        personeria_representante_legal_dos: :personeriaRepresentanteLegalDos,
        direccion_representante_legal_dos: :direccionRepresentanteLegalDos,
        comuna_representante_legal_dos: :comunaRepresentanteLegalDos,
        region_representante_legal_dos: :regionRepresentanteLegalDos,
        ciudad_representante_legal_dos: :ciudadRepresentanteLegalDos,
        pais_representante_legal_dos: :paisRepresentanteLegalDos,
        nombre_representante_legal_tres: :nombreRepresentanteLegalTres,
        apellido_representante_legal_tres: :apellidoRepresentanteLegalTres,
        rut_representante_legal_tres: :rutRepresentanteLegalTres,
        email_rep_legal_tres: :emailRepLegalTres,
        profesion_representante_legal_tres: :profesionRepresentanteLegalTres,
        nacionalidad_representante_legal_tres: :nacionalidadRepresentanteLegalTres,
        estado_civil_representante_legal_tres: :estadoCivilRepresentanteLegalTres,
        personeria_representante_legal_tres: :personeriaRepresentanteLegalTres,
        direccion_representante_legal_tres: :direccionRepresentanteLegalTres,
        comuna_representante_legal_tres: :comunaRepresentanteLegalTres,
        region_representante_legal_tres: :regionRepresentanteLegalTres,
        ciudad_representante_legal_tres: :ciudadRepresentanteLegalTres,
        pais_representante_legal_tres: :paisRepresentanteLegalTres,
        evento_contacto: :eventoContacto,
        fecha_atencion: :fechaAtencion,
        tipo_contacto_cliente: :tipoContactoCliente,
        tipo_contacto: :tipoContacto
      }.freeze

      def initialize domain, client_id = nil, client_secret = nil
        super(domain, client_id, client_secret)
        @token = auth[:token]
      end

      def list payload = nil
        unless payload.nil?
          payload = {
            page: (payload[:page].nil? ? 0 : payload[:page]),
            size: (payload[:size].nil? ? 0 : payload[:size]),
            rut: payload[:rut]
          }
        end
        set_sender("GET", "integrations/customers/rut/#{payload[:rut]}", payload)
      end

      def list_all(data = {})
        params = { page: data[:page] || 0 }
        set_sender("GET", "integrations/customers/list-customers-pageable?#{URI.encode_www_form(params)}")
      end

      def search(data = {})
        params = { rut: data[:rut], phoneNumber: data[:phone_number], email: data[:email] }
          .reject { |_, value| value.nil? }
        raise ArgumentError, 'rut, phone_number or email is required' if params.empty?

        set_sender("GET", "integrations/customers/?#{URI.encode_www_form(params)}")
      end

      def edit(data)
        payload = edit_payload(data)
        raise ArgumentError, 'id is required' if payload[:id].nil? && payload['id'].nil?

        set_sender("PUT", "integrations/customers", payload)
      end

      def anonymize(data)
        raise ArgumentError, 'rut and motivo are required' if data[:rut].nil? || data[:motivo].nil?

        set_sender("PATCH", "integrations/customers/anonymize-data", { rut: data[:rut], motivo: data[:motivo] })
      end

      private

      def edit_payload(value)
        case value
        when Hash
          value.each_with_object({}) do |(key, item), result|
            next if item.nil?
            result[EDIT_FIELDS.fetch(key.to_sym, key)] = edit_payload(item)
          end
        when Array
          value.map { |item| edit_payload(item) }
        else
          value
        end
      end
    end
  end
end
