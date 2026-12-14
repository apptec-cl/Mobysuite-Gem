# Mobysuite

Cliente Ruby para las API de integraciones v1 y v2 de Mobysuite GC.

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'mobysuite'
```

And then execute:

    $ bundle

Or install it yourself as:

    $ gem install mobysuite

## Usage

### API v2

Desde la versión 0.4.0 se puede usar un cliente por dominio. Las clases de v1
siguen disponibles y se pueden usar en la misma aplicación.

```ruby
require 'mobysuite'

gc = Mobysuite::GC2.v2('try')
result = gc.projects.list(page: 0, size: 20)
if result[:response]
  result[:body].each { |project| puts project['name'] }
  puts result[:page][:total_elements]
end

gc.assets.each(project_id: 5, is_primary: true, asset_type: 'DEPARTAMENTO') do |asset|
  puts asset['id']
end
```

El cliente usa `MOBYSUITE_GC2_CLIENT_ID` y `MOBYSUITE_GC2_CLIENT_SECRET`.
Obtiene el token al hacer la primera solicitud y lo comparte entre recursos.
Consulta la [guía y referencia de las 105 operaciones de v2](docs/v2.md)
para usar un token externo, filtrar resultados y realizar escrituras con idempotencia.

## API v1

### Clientes y prospectos

```ruby
require 'mobysuite'

client = Mobysuite::GC2::Client.new('try')
client.list(rut: '17810699-6') # Consulta existente por RUT
client.list_all(page: 0)
client.search(phone_number: '+56912345678', email: 'cliente@example.com')
client.edit(
  id: 123,
  nombre: 'Juan',
  telefono_uno: '+56912345678',
  recibir_novedades: false,
  direccion: { calle: 'Ejemplo 123', municipio: 'Providencia' },
  evento_contacto: { id: 101, observacion: 'Seguimiento', tipo_contacto: { id: 2 } }
)

prospect = Mobysuite::GC2::Prospect.new('try')
prospect.search(page: 0, size: 20, sort: 'fechaCreacion,desc')
prospect.create(
  fName: 'Juan', lName: 'Pérez', rut: '17810699-6',
  email: 'cliente@example.com', phone: '+56912345678',
  project_id: 1, information_medium: 'Web', contact_type: 'Formulario',
  comuna: 'Providencia', email_owner: 'asesor@example.com',
  board: 'Prospectos', substate: 'Primer contacto',
  capacidad_ahorro_mensual: 500000, accept_terms_and_conditions: true
)
```

`Client#list` mantiene su consulta por RUT. `list_all` consulta el listado paginado
y acepta `page` (por defecto `0`). `search` requiere al menos uno de `rut`,
`phone_number` o `email`; los filtros se codifican en la URL.

`edit` requiere `id` y acepta todos los campos originales del payload de edición
de Postman, o sus equivalentes en snake_case: `fecha_nacimiento`, `renta_real`,
`numero_propiedades_dfl2`, `estado_formulario_pep`, `nombre_representante_legal_dos`,
etc. La misma conversión se aplica dentro de `evento_contacto`. Las claves de
`direccion` conservan sus nombres (`calle`, `ciudad`, `municipio`, `estado`, `pais`,
`referencia`). Los campos `nil` se omiten; `false` y `0` se envían.

Para anonimizar los datos personales de un cliente, se usa
`client.anonymize(rut: '17810699-6', motivo: 'Solicitud del cliente')`.
Ambos campos son obligatorios. Esta llamada modifica los datos del cliente.

`Prospect#search` acepta `page`, `size` (ambos por defecto `0`) y `sort` opcional.
`Prospect#create` conserva sus claves anteriores y agrega estos opcionales:
`comuna`, `phone_alt`, `birthday`, `email_owner`, `contact_type`, `tracker`,
`board`, `substate`, `capacidad_ahorro_mensual`, `rating`, `renta_real_codeudor`,
`renta_real`, `accept_terms_and_conditions`. Este último se envía con el nombre
`acceptTermsAndContions`, tal como aparece en el body de Postman.

El request “Event without Customer” tiene una discrepancia entre su URL y su
descripción en Postman; su ruta específica queda pendiente de confirmar.

Para mover un lead de columna identificándolo por teléfono:

```ruby
prospect.move_column(
  phone: '+56972154899',
  board_column: 'No gestionado',
  sub_status: 'subestado2',
  rating: 'MUY_ALTA'
)
```

`phone` y `board_column` son obligatorios para este método. `sub_status` y
`rating` se omiten si son `nil`. Envía `boardColumn` y `subStatus` al endpoint
`integrations/prospect/entry-edition` (con `prospect` en singular).
Utiliza `POST`, confirmado por el usuario. No se ha probado contra el backend.

### Metadata Timeline

Permite crear y consultar entradas del timeline de clientes, además de cambiar
su visibilidad mediante `integrations/metadata-timeline`.

```ruby
require 'mobysuite'

timeline = Mobysuite::GC2::MetadataTimeline.new('try')
result = timeline.create(
  event_id: 123,
  title: 'Mensaje recibido',
  subtitle: 'Consulta por proyecto',
  source: 'WhatsApp',
  hide: false,
  metadata_timeline_date: '2026-11-02T15:30:00Z',
  metadata_timeline: { Canal: 'WhatsApp', Mensaje: 'Quiero información' }
)

timeline.list(event_id: 123)
timeline.list(customer_rut: '17.810.699-6', sort: 'desc')

if result[:response]
  id = result[:body]['metadataTimeline']['id']
  timeline.change_visibility(id: id, hidden: true)
  timeline.change_visibility(id: id, hidden: false, user_name: 'usuario')
end
```

Para crear por cliente, reemplaza `event_id` por `rut_customer` y, opcionalmente,
`project_id`. Debes proporcionar exactamente uno de `event_id` o `rut_customer`.
`metadata_timeline` es obligatorio y acepta un Hash/Array (serializado por la
gema) o un string JSON ya serializado. Los demás campos se omiten si son `nil`.
`metadata_timeline_date` acepta fecha ISO 8601 o `YYYY-MM-DD`; si se omite, la API
usa la fecha de registro.

`list` requiere `event_id` o `customer_rut`. `sort` acepta `asc` o `desc`.
La creación envía `rutCustomer` y `hide`; la consulta usa `customerRut` y el
cambio de visibilidad usa `hidden`. `change_visibility` requiere `id` y un
booleano `hidden`; `user_name` es opcional y debe corresponder a un usuario existente.
Todas las operaciones devuelven la respuesta normalizada en `:response` y `:body`.

## Development

To build the gem, run the following command:

```ruby
gem build mobysuite.gemspec
```

## Test

```rubyr
spec

rspec spec/client_spec.rb
```
