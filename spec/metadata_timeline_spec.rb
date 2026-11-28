require 'mobysuite'

RSpec.describe Mobysuite::GC2::MetadataTimeline do
  subject(:timeline) { described_class.allocate }

  it 'authenticates with the common constructor' do
    allow_any_instance_of(described_class).to receive(:auth).and_return(token: 'test-token')
    expect(described_class.new('try').token).to eq('test-token')
  end

  it 'creates an entry by event, serializing metadata and retaining false' do
    data = {
      event_id: 123, title: 'Mensaje', subtitle: 'Consulta', source: 'WhatsApp',
      hide: false, metadata_timeline_date: '2026-11-02',
      metadata_timeline: { 'Mensaje' => 'Hola, quiero información' }
    }.freeze
    expect(timeline).to receive(:set_sender).with('POST', 'integrations/metadata-timeline', {
      eventId: 123, title: 'Mensaje', subtitle: 'Consulta', source: 'WhatsApp',
      hide: false, metadataTimelineDate: '2026-11-02',
      metadataTimeline: JSON.generate(data[:metadata_timeline])
    }).and_return(response: true, body: { 'metadataTimeline' => { 'id' => 99 } })
    expect(timeline.create(data)[:body]['metadataTimeline']['id']).to eq(99)
  end

  it 'creates by RUT and project without double encoding a JSON string' do
    expect(timeline).to receive(:set_sender).with('POST', 'integrations/metadata-timeline', {
      rutCustomer: '17.810.699-6', projectId: 1, metadataTimeline: '{"Canal":"Email"}'
    })
    timeline.create(rut_customer: '17.810.699-6', project_id: 1, metadata_timeline: '{"Canal":"Email"}')
  end

  it 'rejects missing or ambiguous identifiers and missing metadata before sending' do
    expect(timeline).not_to receive(:set_sender)
    expect { timeline.create(metadata_timeline: '{}') }.to raise_error(ArgumentError)
    expect { timeline.create(event_id: 1, rut_customer: '17.810.699-6', metadata_timeline: '{}') }.to raise_error(ArgumentError)
    expect { timeline.create(event_id: 1) }.to raise_error(ArgumentError, /metadata_timeline/)
  end

  it 'lists by event without a GET body' do
    expect(timeline).to receive(:set_sender).with('GET', 'integrations/metadata-timeline?eventId=123')
    timeline.list(event_id: 123)
  end

  it 'encodes customer filters and ordering in the query string' do
    expect(timeline).to receive(:set_sender).with('GET', 'integrations/metadata-timeline?customerRut=17.810.699-6&sort=desc')
    timeline.list(customer_rut: '17.810.699-6', sort: 'desc')
  end

  it 'rejects an unfiltered list' do
    expect(timeline).not_to receive(:set_sender)
    expect { timeline.list }.to raise_error(ArgumentError)
  end

  [true, false].each do |hidden|
    it "sets visibility to #{hidden} with an optional author" do
      expect(timeline).to receive(:set_sender).with('PATCH', 'integrations/metadata-timeline/99', { hidden: hidden, userName: 'usuario' })
      timeline.change_visibility(id: 99, hidden: hidden, user_name: 'usuario')
    end
  end

  it 'omits the author when not supplied' do
    expect(timeline).to receive(:set_sender).with('PATCH', 'integrations/metadata-timeline/99', { hidden: true })
    timeline.change_visibility(id: 99, hidden: true)
  end

  it 'requires an identifier and boolean visibility' do
    expect(timeline).not_to receive(:set_sender)
    expect { timeline.change_visibility(hidden: true) }.to raise_error(ArgumentError)
    expect { timeline.change_visibility(id: 99) }.to raise_error(ArgumentError)
    expect { timeline.change_visibility(id: 99, hidden: 'false') }.to raise_error(ArgumentError)
  end
end
