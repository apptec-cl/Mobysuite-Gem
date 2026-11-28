require 'mobysuite'

RSpec.describe Mobysuite::GC2::Prospect, 'offline requests' do
  subject(:prospect) { described_class.allocate }

  it 'moves a lead by phone with the exact column, substatus and rating API keys' do
    data = {
      phone: '+56972154899', board_column: 'No gestionado',
      sub_status: 'subestado2', rating: 'MUY_ALTA'
    }.freeze
    response = { response: true, body: { 'success' => true } }
    expect(prospect).to receive(:set_sender).with('POST', 'integrations/prospect/entry-edition', {
      phone: '+56972154899', boardColumn: 'No gestionado',
      subStatus: 'subestado2', rating: 'MUY_ALTA'
    }).and_return(response)
    expect(prospect.move_column(data)).to eq(response)
  end

  it 'omits optional substatus and rating when moving a lead' do
    expect(prospect).to receive(:set_sender).with('POST', 'integrations/prospect/entry-edition', {
      phone: '+56972154899', boardColumn: 'No gestionado'
    })
    prospect.move_column(phone: '+56972154899', board_column: 'No gestionado', sub_status: nil, rating: nil)
  end

  it 'requires a phone and destination column before sending a move' do
    expect(prospect).not_to receive(:set_sender)
    expect { prospect.move_column(phone: '+56972154899') }.to raise_error(ArgumentError)
    expect { prospect.move_column(board_column: 'No gestionado') }.to raise_error(ArgumentError)
  end

  it 'searches with pagination and encoded ordering' do
    expect(prospect).to receive(:set_sender).with('GET', 'integrations/prospects/search?page=0&size=1&sort=fechaCreacion%2Cdesc')
    prospect.search(page: 0, size: 1, sort: 'fechaCreacion,desc')
  end

  it 'defaults pagination to zero and omits nil sort' do
    expect(prospect).to receive(:set_sender).with('GET', 'integrations/prospects/search?page=0&size=0')
    prospect.search
  end

  it 'sends the additional lead fields without changing legacy fields or the input' do
    data = {
      fName: 'Juan', lName: 'Pérez', project_id: 1, dni: false, isSync: false,
      comuna: 'Providencia', phone_alt: '+56912345678', birthday: '1990-05-14',
      email_owner: 'asesor@example.com', contact_type: 'Compra', tracker: 'web',
      board: 'Prospectos', substate: 'Primer contacto', capacidad_ahorro_mensual: 0,
      rating: 'MUY_ALTA', renta_real_codeudor: 0, renta_real: 1000000,
      accept_terms_and_conditions: false, metadata_timeline: '{"canal":"web"}'
    }.freeze
    expect(prospect).to receive(:set_sender).with('POST', 'integrations/customers', hash_including(
      fName: 'Juan', lName: 'Pérez', project_id: 1, dni: false, isSync: false,
      source: 'CENTRALIZADOR', comuna: 'Providencia', phoneAlt: '+56912345678', birthday: '1990-05-14',
      emailOwner: 'asesor@example.com', contactType: 'Compra', tracker: 'web',
      board: 'Prospectos', substate: 'Primer contacto', capacidadAhorroMensual: 0,
      rating: 'MUY_ALTA', rentaRealCodeudor: 0, rentaReal: 1000000,
      acceptTermsAndContions: false, metadataTimeline: '{"canal":"web"}'
    ))
    prospect.create(data)
  end

  it 'keeps project name precedence and omits absent optional fields' do
    expect(prospect).to receive(:set_sender) do |method, path, payload|
      expect(method).to eq('POST')
      expect(path).to eq('integrations/customers')
      expect(payload[:projectName]).to eq('Proyecto')
      expect(payload).not_to have_key(:project_id)
      [:comuna, :phoneAlt, :birthday, :emailOwner, :contactType, :tracker, :board,
       :substate, :capacidadAhorroMensual, :rating, :rentaRealCodeudor, :rentaReal,
       :acceptTermsAndContions].each { |key| expect(payload).not_to have_key(key) }
    end
    prospect.create(project_name: 'Proyecto', project_id: 1, phone_alt: nil)
  end
end
