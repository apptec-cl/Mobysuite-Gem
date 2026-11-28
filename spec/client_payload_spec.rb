require 'mobysuite'

RSpec.describe Mobysuite::GC2::Client, 'offline requests' do
  subject(:client) { described_class.allocate }

  it 'preserves the existing RUT lookup and pagination contract' do
    expect(client).to receive(:set_sender).with('GET', 'integrations/customers/rut/17810699-6', {
      rut: '17810699-6', page: 0, size: 10
    })
    client.list(rut: '17810699-6', page: 0, size: 10)
  end

  it 'lists customers with the documented page filter' do
    expect(client).to receive(:set_sender).with('GET', 'integrations/customers/list-customers-pageable?page=2')
    client.list_all(page: 2)
  end

  it 'defaults to page zero' do
    expect(client).to receive(:set_sender).with('GET', 'integrations/customers/list-customers-pageable?page=0')
    client.list_all
  end

  it 'encodes phone plus signs and email query characters without a GET body' do
    expect(client).to receive(:set_sender) do |method, path|
      expect(method).to eq('GET')
      expect(path.split('?').first).to eq('integrations/customers/')
      expect(URI.decode_www_form(path.split('?').last).to_h).to eq(
        'rut' => '17810699-6', 'phoneNumber' => '+56912345678', 'email' => 'test+ventas@example.com'
      )
    end
    client.search(rut: '17810699-6', phone_number: '+56912345678', email: 'test+ventas@example.com')
  end

  it 'requires a customer search filter' do
    expect(client).not_to receive(:set_sender)
    expect { client.search }.to raise_error(ArgumentError)
  end

  it 'maps nested updates while preserving false and zero and omitting nil' do
    data = {
      id: 123, nombre: 'Juan', telefono_uno: '+56912345678', recibir_novedades: false,
      renta_real: 0, numero_propiedades_dfl2: '1', estado_formulario_pep: 'Aprobado',
      misma_direccion_persona_juridica_representante_legal: false,
      nombre_representante_legal_dos: 'Ana', fecha_laboral_salida: nil,
      direccion: { calle: 'Ejemplo 123', ciudad: nil }.freeze,
      evento_contacto: { fecha_atencion: '2026-11-27', tipo_contacto: { id: 2 }.freeze }.freeze
    }.freeze
    expect(client).to receive(:set_sender).with('PUT', 'integrations/customers', {
      id: 123, nombre: 'Juan', telefonoUno: '+56912345678', recibirNovedades: false,
      rentaReal: 0, numeroPropiedadesDFL2: '1', estadoFormularioPEP: 'Aprobado',
      mismaDireccionPersonaJuridicaRepresentanteLegal: false,
      nombreRepresentanteLegalDos: 'Ana', direccion: { calle: 'Ejemplo 123' },
      eventoContacto: { fechaAtencion: '2026-11-27', tipoContacto: { id: 2 } }
    }).and_return(response: true, body: { 'success' => true })
    expect(client.edit(data)).to eq(response: true, body: { 'success' => true })
  end

  it 'also accepts original API field names from parsed JSON' do
    expect(client).to receive(:set_sender).with('PUT', 'integrations/customers', {
      'id' => 123, 'telefonoUno' => '+56912345678', 'eventoContacto' => { 'tipoContacto' => { 'id' => 2 } }
    })
    client.edit('id' => 123, 'telefonoUno' => '+56912345678', 'eventoContacto' => { 'tipoContacto' => { 'id' => 2 } })
  end

  it 'requires an identifier before updating' do
    expect(client).not_to receive(:set_sender)
    expect { client.edit(nombre: 'Juan') }.to raise_error(ArgumentError, /id/)
  end

  it 'requires an id for edits' do
    expect(client).not_to receive(:set_sender)
    expect { client.edit(nombre: 'Juan') }.to raise_error(ArgumentError)
  end

  it 'sends only the customer and reason for anonymization' do
    expect(client).to receive(:set_sender).with('PATCH', 'integrations/customers/anonymize-data', {
      rut: '17810699-6', motivo: 'Solicitud del cliente'
    })
    client.anonymize(rut: '17810699-6', motivo: 'Solicitud del cliente', nombre: 'Ignorado')
  end

  it 'requires a RUT and reason before anonymizing' do
    expect(client).not_to receive(:set_sender)
    expect { client.anonymize(rut: '17810699-6') }.to raise_error(ArgumentError)
    expect { client.anonymize(motivo: 'Solicitud') }.to raise_error(ArgumentError)
  end
end
