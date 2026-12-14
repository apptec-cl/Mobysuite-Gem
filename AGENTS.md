# Gema `mobysuite` — Guía para IA

Documento de referencia destinado a agentes de IA que deban entender, usar o mantener este repositorio. Este proyecto no es la API de Mobysuite: es una **gema Ruby cliente** que traduce métodos Ruby a solicitudes HTTP contra la API GC2 de Mobysuite.

Antes de modificar un endpoint, se debe revisar su implementación en `lib/mobysuite/gc2/` y su spec correspondiente. El código es la fuente de verdad cuando este documento, el README y los tests difieran.

- **Nombre:** `mobysuite`
- **Versión actual:** `0.4.0` ([version.rb](lib/mobysuite/version.rb))
- **Lenguaje:** Ruby (`.ruby-version` fija la versión del proyecto)
- **Dependencias runtime:** `httparty`, `dotenv`
- **Propósito:** cliente HTTP para las API v1 y v2 de Mobysuite GC2.

## API v2

La [referencia de v2](docs/v2.md) describe el cliente `Mobysuite::GC2.v2(domain)`
y los recursos de `lib/mobysuite/gc2/v2/`. Comparten un transporte por cliente
con verificación TLS y autenticación diferida. Los métodos de lectura envían
los filtros en la URL. En cambios parciales, un `nil` explícito envía `null`.
Las pruebas en `spec/v2/` simulan HTTP y no modifican datos reales.
Al agregar un recurso, cargarlo desde `lib/mobysuite/gc2/v2.rb` y registrarlo en
`V2::Client::RESOURCES`. Las secciones de arquitectura y endpoints que siguen
describen la implementación de v1.

---

## 1. Arquitectura

```
Mobysuite (módulo raíz)
└── GC2 (espacio de la API GC2)
    ├── Quote        — cotizaciones
    ├── Prospect     — leads / chatbot / badge
    ├── Asset        — bienes (departamentos, estacionamientos, bodegas)
    ├── Project      — proyectos inmobiliarios
    ├── Parameter    — tablas de parámetros
    ├── Booking      — reservas
    ├── Opportunity  — oportunidades / cálculo de pie
    ├── Amc          — Asistente Mobysuite Cliente (documentos / sidebar / content)
    ├── Contract     — contratos (listar / reversar)
    ├── Meet         — Mobymeet (videollamadas)
    ├── Payment      — pagos
    ├── Client       — clientes (búsqueda por RUT)
    ├── Firm         — confirmación de firma digital
    ├── Deed         — escrituras (fecha de entrega)
    ├── Sso          — login de usuarios e introspección de tokens
    └── MetadataTimeline — crear, listar y cambiar visibilidad del timeline
```

### Archivos principales

- `lib/mobysuite.rb`: punto de entrada; carga autenticación y todas las clases GC2.
- `lib/mobysuite/auth.rb`: transporte HTTP, autenticación y normalización de respuestas.
- `lib/mobysuite/gc2/*.rb`: una clase cliente por área funcional de la API.
- `lib/mobysuite/version.rb`: versión publicada de la gema.
- `spec/*_spec.rb`: pruebas, en su mayoría de integración contra el dominio `try`.
- `mobysuite.gemspec`: metadatos, archivos incluidos y dependencias.
- `README.md`: documentación pública básica; actualmente es menos completa que este archivo.

Las clases cliente de GC2 heredan de `AuthorizationGc2` ([auth.rb](lib/mobysuite/auth.rb)), que centraliza:

- Lectura de credenciales (`.env` o argumentos del constructor).
- Obtención del bearer token vía OAuth2 `client_credentials`.
- Construcción del request HTTP con `HTTParty` (GET/POST/PUT).
- Normalización de la respuesta a `{ response: <bool>, body: <parsed>, response_code: <int?> }`.

`Mobysuite::GC2::Sso` es la excepción: no hereda de `AuthorizationGc2`, porque
consume los endpoints OAuth de login e introspección del SSO en lugar de los
endpoints `v1/api`.

Constante de namespace: `NAMESPACE = "v1/api"`.
URL final: `https://<domain>-api.mobysuite.com/v1/api/<path>`.

---

## 2. Autenticación

### 2.1 Credenciales

Se leen en este orden:

1. Variables de entorno (vía `dotenv`, archivo `.env`):
   - `MOBYSUITE_GC2_CLIENT_ID`
   - `MOBYSUITE_GC2_CLIENT_SECRET`
2. Si no están definidas, se usan los argumentos pasados al constructor.

`client_secret` es un atributo protegido: puede usarse internamente para
autenticar, pero no puede leerse ni modificarse mediante
`obj.client_secret`.

Ejemplo `.env`:

```bash
MOBYSUITE_GC2_CLIENT_ID=tu_client_id
MOBYSUITE_GC2_CLIENT_SECRET=tu_client_secret
```

### 2.2 Constructor común

Todas las clases comparten la misma firma:

```ruby
ClassName.new(domain, client_id = nil, client_secret = nil)
```

- `domain` (**obligatorio**): subdominio del cliente (ej. `"try"`, `"demo"`, `"midomain"`). Se inyecta en la URL: `https://try-api.mobysuite.com/...`.
- `client_id`, `client_secret`: opcionales si están en `.env`.

El constructor de cada clase llama a `auth` y guarda el token internamente, así que **no es necesario autenticar manualmente** antes de invocar métodos.

```ruby
require 'mobysuite'

quote = Mobysuite::GC2::Quote.new("try")
# token ya disponible vía @token
```

### 2.3 Formato de respuesta universal

`set_sender` normaliza las respuestas HTTP conocidas y devuelve:

```ruby
{ response: true,  body: <parsed_response> }                       # 200, 201
{ response: false, body: <parsed_response>, response_code: 401 }   # reintenta auth
{ response: false, body: <parsed_response>, response_code: 4xx/5xx }
```

Para verificar éxito: `result[:response] == true`. Datos en `result[:body]`.

Advertencias importantes:

- Las solicitudes usan `verify: false`; actualmente no se valida el certificado TLS.
- `GET` envía el tercer argumento como `body`, aunque varios métodos también construyen parámetros en la URL.
- Existen ramas de transporte para `GET`, `POST`, `PUT` y `PATCH`.
- Un `401` llama nuevamente a `auth(1)`, pero la solicitud original no se reenvía automáticamente.
- `auth` rescata excepciones y normalmente las convierte en `{ token: nil, response: false, msg: error }`.

---

## 3. Convenciones de los métodos

- La mayoría de los métodos reciben un `Hash` con claves `Symbol`, llamado normalmente `payload` o `data`.
- Preferir claves de entrada en **snake_case** (`project_id`, `client_rut`) al agregar funcionalidad nueva.
- Internamente se mapean a las claves **camelCase** que espera la API (`projectId`, `cName`).
- Los campos opcionales se incluyen sólo si no son `nil` (patrón `payload.merge!(key: data[:x]) unless data[:x].nil?`).
- Hay contratos heredados con nombres mixtos como `fName`, `discountId`, `tipePay` e `isSync`; no renombrarlos sin considerar compatibilidad hacia atrás.
- Algunos métodos `list` aceptan `page` y `size`; donde están implementados, normalmente usan `0/0` por defecto.
- La gema hace poca validación local. No asumir que una clave documentada como necesaria producirá siempre un `ArgumentError`; muchos métodos envían `nil` y dejan la validación a la API.

---

## 4. Referencia por clase

> Nota: los nombres de claves de entrada se documentan tal como aparecen en el código fuente. Algunos endpoints aceptan claves mixtas (snake_case y camelCase) — usar exactamente las indicadas.

### 4.1 `Mobysuite::GC2::Quote` — [quote.rb](lib/mobysuite/gc2/quote.rb)

#### `create(payload)`
`POST integrations/quotes`

Crea una cotización.

**Claves obligatorias:** `rut` (o `dni`), `fName`, `lName`, `email`, `phone`, `source`, `contact`, `project_id`, `assets`.

**Claves opcionales:** `dni`, `userId`, `profesion`, `comuna`, `ageRange`, `destinationPurchase`, `receiveNews`, `observation`, `rentRange`, `sex`, `discountId`, `utm_campaign`, `utm_content`, `utm_medium`, `utm_source`, `utm_term`.

```ruby
quote.create(
  rut: "14603229-k",
  fName: "Pepe", lName: "Cuenca",
  email: "pepe@cuenca.com", phone: "+56986565633",
  source: "COTIZADOR WEB", contact: "COTIZADOR WEB",
  project_id: 5,
  assets: [{ id: 1234 }]
)
```

#### `calculate_gloss(payload)`
`GET integrations/quotes/caculate-gloss?...`

Calcula la glosa de dividendo y cuotas. Requiere `years`, `rate`, `constant`, `mortgageCredit`, `fees` y `feesTotalAmmount`. Si falta alguno devuelve `{ response: false, body: nil, msg: ... }` sin llamar a la API. Cuando la respuesta es exitosa, extrae desde `gloss` y `feesGloss` los valores `years`, `dividendUf`, `rate`, `dividend`, `minimumIncome`, `fees` y `feesUf`.

---

### 4.2 `Mobysuite::GC2::Prospect` — [prospect.rb](lib/mobysuite/gc2/prospect.rb)

#### `create(data)`
`POST integrations/customers`

Crea un prospecto/lead.

**Claves principales:** `rut`, `fName`, `lName`, `bussines_name_type`, `email`, `phone`, `rango_renta`, `information_medium`, `observation`, `source` (default `"CENTRALIZADOR"`), `cip`, utm_*, `isSync` (default `false`), `dni` (default `false`).
**Identificación de proyecto:** `project_name` **o** `project_id` (excluyente).
**Opcionales:** `tipo_comprador`, `metadata`, `metadata_timeline`, `board_column`, `user_id`.

También admite `comuna`, `phone_alt`, `birthday`, `email_owner`, `contact_type`,
`tracker`, `board`, `substate`, `capacidad_ahorro_mensual`, `rating`,
`renta_real_codeudor`, `renta_real` y `accept_terms_and_conditions`. Este último
se envía como `acceptTermsAndContions` (nombre del body de Postman).
Los nuevos opcionales se omiten cuando son `nil`, conservando `false` y `0`.

#### `search(data = {})`
`GET integrations/prospects/search?page=&size=[&sort=]`

Acepta `page` y `size` (por defecto `0`) y `sort` opcional, por ejemplo
`fechaCreacion,desc`. La query se codifica con `URI.encode_www_form`, sin body GET.
El endpoint de eventos sin cliente queda pendiente porque la URL del request de
Postman difiere de la ruta indicada en su descripción.

```ruby
prospect.create(
  rut: "17.810.699-6",
  fName: "Soporte", lName: "Mobysuite",
  bussines_name_type: "PERSONA_NATURAL",
  email: "soporte@mobysuite.com", phone: "+56972154899",
  project_id: 1,
  information_medium: "INSTAGRAM"
)
```

#### `badge(data)`
`POST integrations/badge`

Crea un badge (notificación de canal — WhatsApp, etc).

**Claves:** `module`, `value`, `message`, `chatbot`, `phone_id`. Opcionales: `project_id`, `chatb_id`, `asset_id`.

#### `move_column(data)`
`POST integrations/prospect/entry-edition`

Mueve un lead identificado por `phone` a `board_column` (→ `boardColumn`).
Ambas claves se requieren localmente; si falta alguna, lanza `ArgumentError`.
Opcionales: `sub_status` (→ `subStatus`) y `rating`, omitidos si son `nil`.
No confundir `subStatus` de este endpoint con `substate` de creación.
El verbo `POST` fue confirmado por el usuario. El comportamiento real del backend
no se ha validado en vivo.

#### `chatbot(data)`
`POST integrations/chatbot`

Registra interacción de chatbot. **Claves:** `phone`, `chatbot`. Opcional: `project_id`.

---

### 4.3 `Mobysuite::GC2::Asset` — [asset.rb](lib/mobysuite/gc2/asset.rb)

#### `list(payload)`
`GET integrations/assets?...`

Lista bienes disponibles filtrando por query string.
**Filtros:** `project_id`, `department_typology`, `asset_number`, `asset_type`, `project_stage`, `page` (def. 0), `size` (def. 0). Los `nil` se descartan.

```ruby
asset.list(project_id: 5)
```

#### `list_all(payload)`
`GET integrations/assets/all-assets?...` — mismos filtros que `list`, incluye no disponibles.

#### `types(payload)`
`GET integrations/asset-types/project/<project_id>?page=&size=`

Tipos de bien por proyecto. `project_id` es **obligatorio**.

#### `client_assets_project(payload)`
`GET integrations/assets/list-client-assets-by-project?project=<project_id>`

Bienes de cliente por proyecto. Clave: `project_id`.

#### `edit(payload)`
`POST integrations/assets` (envía `[payload]`)

Edita un bien. Opcionales: `asset_status`, `id`, `id_erp`.

---

### 4.4 `Mobysuite::GC2::Project` — [project.rb](lib/mobysuite/gc2/project.rb)

#### `list(payload = nil)`
`GET integrations/projects`

Lista proyectos. Paginación: `page`, `size`.

---

### 4.5 `Mobysuite::GC2::Parameter` — [parameter.rb](lib/mobysuite/gc2/parameter.rb)

#### `table(payload)`
`GET integrations/parameters/table/<payload>`

`payload` es el identificador de la tabla (string/symbol) — se concatena a la URL.

#### `table_with_filter(payload, filter = nil)`
`GET parameters/table/<payload>[/parent/<filter>]`

Misma lógica que `table`, sin el prefijo `integrations`. El filtro es opcional:
si se omite o es `nil`, no se agrega `/parent/<filter>`.

```ruby
parameter.table_with_filter("COMUNA")
parameter.table_with_filter("COMUNA", 13)
```

---

### 4.6 `Mobysuite::GC2::Booking` — [booking.rb](lib/mobysuite/gc2/booking.rb)

#### `create(payload)`
`POST integrations/booking`

**Claves:** `quote_code`, `auth_code`, `card_number`, `total_payments`, `interest_free_payments`, `rut`, `first_name`, `last_name`, `email`, `phone`, `address`, `number`, `commune`, `city`, `tipe_pay`.

**Claves opcionales:** `birth_date` (→ `birthDate`), `nationality`, `profession`, `marital_status` (→ `maritalStatus`), `patrimonial_regime` (→ `patrimonialRegime`). Se omiten cuando son `nil`. `commune` se envía con el mismo nombre y mantiene su comportamiento existente.

---

### 4.7 `Mobysuite::GC2::Opportunity` — [opportunity.rb](lib/mobysuite/gc2/opportunity.rb)

#### `list(payload = nil)`
`GET integrations/assets/available-opportunities[?project=<id>]`

Opcionales: `project`, `page`, `size`.

#### `calculate_payment_plan(payload)`
`POST integrations/assets/calculate-payment-plan`

**Claves:** `discountId`, `assets`, `customer`.

---

### 4.8 `Mobysuite::GC2::Amc` — [amc.rb](lib/mobysuite/gc2/amc.rb)

| Método | Endpoint | Clave |
|--------|----------|-------|
| `documents(payload)` | `GET integrations/amc/documents/<contract_id>` | `contract_id` |
| `sidebar(payload)` | `GET integrations/amc/sidebar-content/<project_id>` | `project_id` |
| `content(payload)` | `GET integrations/amc/content/<project_id>` | `project_id` |

---

### 4.9 `Mobysuite::GC2::Contract` — [contract.rb](lib/mobysuite/gc2/contract.rb)

#### `list(payload = {})`
`GET integrations/contracts?...`

**Filtros opcionales (al menos uno recomendado):**
- `contract_format` → `cFormat`
- `client_id` → `cId`
- `client_rut` → `cName`
- `e_contract` → `eContract`
- `contract_id` → `contract`

```ruby
contract.list(client_rut: "19464782-4")
contract.list(client_id: 96759)
contract.list(e_contract: 3)
```

#### `reverse(data = {})`
`POST integrations/contracts/reverse`

Reversa/desistimiento de contrato. **Identificación (excluyente):** `contract_id` **o** la pareja `numero_bien` + `tipo_bien`.

**Datos opcionales del desistimiento:** `tipo`, `monto`, `multa`, `multa_moneda_local`, `devolucion`, `retencion`, `observacion`.

```ruby
contract.reverse(
  numero_bien: "E-15",
  tipo_bien: "ESTACIONAMIENTO",
  tipo: "DESISTIMIENTO",
  monto: 1500.0,
  devolucion: 1500.0,
  observacion: "Desistimiento dentro del plazo legal"
)
```

#### `change_state(data = {})`
`POST integrations/contracts/sync-state`

Sincroniza el estado de un contrato. Lo identifica mediante `contract_id` o mediante `numero_bien` + `tipo_bien`, y envía `contract_state` como `nuevoEstado`.

---

### 4.10 `Mobysuite::GC2::Meet` — [meet.rb](lib/mobysuite/gc2/meet.rb)

#### `create(data)`
`POST integrations/mobymeet`

Agenda Mobymeet. **Claves:** `dni`, `rut`, `fName`, `lName`, `email`, `phone`, `informationMedium`, `observation`, `token`, `users`, `project_id`, `fechaProgramada`. `contactType` se fija a `"MOBYMEET"`.

#### `accept_reject(data)`
`POST integrations/mobymeet/accept-reject`

**Claves:** `id` (→ `contactEventId`), `accept` (→ `status`). Opcionales: `observation`, `urlVideoConf`.

---

### 4.11 `Mobysuite::GC2::Payment` — [payment.rb](lib/mobysuite/gc2/payment.rb)

#### `find(payment_code)`
`GET integrations/payments?paymentCode=<payment_code>` — recibe el código directo, no un hash.

#### `pay(data)`
`POST integrations/payments`

Registra un pago. Debe recibir **exactamente uno** de estos identificadores:

- `pay_id` → se envía como `payId`.
- `pay_code` → se envía como `payCode`.

Si ambos están presentes, o si faltan ambos, lanza `ArgumentError`. Las demás claves son `auth_code`, `card_number`, `amount`, `total_payments` e `interest_free_payments`. Son opcionales `tipePay` y `constant_date`.

#### `change_status(data)`
`POST integrations/payments/change-status`

Actualiza el estado contable de los recibos documentados asociados a un pago.
El pago se identifica mediante `id`, `code` o ambos. La clave obligatoria
`accounting_status` se envía a la API como `estadoContable`; `code` se envía
como `codigo`.

Payload enviado al servicio:

```json
{
  "id": 1,
  "codigo": "P-ASDJA1993",
  "estadoContable": "PAGADO"
}
```

`id` y `codigo` son opcionales individualmente, pero se debe proporcionar al
menos uno.

```ruby
payment.change_status(
  code: "P-WZKW13853",
  accounting_status: "CONCILIADO"
)
```

Estados contables admitidos y estado resultante de los recibos:

| `accounting_status` | Estado del recibo |
|---------------------|-------------------|
| `DEPOSITADO` | `CANCELADO` |
| `TRANSFERENCIA` | `CANCELADO` |
| `TRANSBANK` | `CANCELADO` |
| `VALE_VISTA` | `CANCELADO` |
| `CONCILIADO` | `CANCELADO` |
| `EMPTY` | `VIGENTE` |
| `EN_CARTERA` | `VIGENTE` |
| `EN_CUSTODIA` | `VIGENTE` |
| `TRANSBANK_POR_PAGAR` | `VIGENTE` |
| `CHEQUE_EN_GARANTIA` | `VIGENTE` |
| `CHEQUE_RESCATADO` | `VIGENTE` |
| `PROTESTADO` | `VIGENTE` |
| `OBSERVADO` | `VIGENTE` |

La API recalcula el estado general del pago después de actualizar los recibos:

- Si todos quedan en `CANCELADO`, el pago queda en `PAGADO`.
- Si al menos uno queda en `VIGENTE` o `EMPTY`, el pago queda en `DOCUMENTADO`.
- Los recibos marcados intencionalmente como no pagados (`estadoPago = EMPTY`)
  no son modificados por este endpoint.

El método lanza `ArgumentError` cuando no se entrega `id` ni `code`, o cuando
falta `accounting_status`. La validez del estado contable es verificada por la
API; un valor que no pertenece a la tabla anterior produce una respuesta HTTP
400 normalizada por la gema.

#### `reverse_payments(data)`
`POST integrations/payments/reverse-payments`

Reversa uno o varios pagos mediante exactamente uno de estos identificadores:

- `payment_ids` → se envía como `paymentIds`.
- `receipt_payment_ids` → se envía como `receiptPaymentIds`.

Ambas claves reciben un arreglo de IDs. `comment` contiene el motivo o detalle
de la operación.

```ruby
payment.reverse_payments(
  payment_ids: [1000, 1001, 1002],
  comment: "Reversa masiva o rechazo de pago"
)
```

También puede realizarse mediante IDs de recibos:

```ruby
payment.reverse_payments(
  receipt_payment_ids: [50_001, 50_002],
  comment: "Rechazo de pago"
)
```

El método lanza `ArgumentError` cuando ambos tipos de identificadores están
presentes o cuando faltan ambos.

#### `active_payment_info(data)`
`GET integrations/payments/add-automated-payments-info?...`

Recibe `asset_id` **o** `contract_id`, más `type`.

---

### 4.12 `Mobysuite::GC2::Client` — [client.rb](lib/mobysuite/gc2/client.rb)

#### `list(payload = nil)`
`GET integrations/customers/rut/<rut>`

**Clave:** `rut` (obligatoria). Opcionales `page`, `size`.

#### `list_all(data = {})`
`GET integrations/customers/list-customers-pageable?page=<page>`

Acepta `page`, por defecto `0`. No reemplaza el comportamiento de `list`.

#### `search(data = {})`
`GET integrations/customers/?rut=&phoneNumber=&email=`

Requiere al menos una clave no `nil`: `rut`, `phone_number` o `email`.
La query se codifica con `URI.encode_www_form` y no se envía body GET.

#### `edit(data)`
`PUT integrations/customers`

Requiere `id`. Acepta las claves originales del API o equivalentes snake_case
definidos en `Client::EDIT_FIELDS`, también dentro de `evento_contacto`.
Incluye datos personales, contacto, dirección, empleo, ingresos, cónyuge,
proyecto, PEP/ROS y tres representantes legales. No modifica el hash de entrada.
Omite valores `nil` recursivamente, conservando `false` y `0`.

#### `anonymize(data)`
`PATCH integrations/customers/anonymize-data`

Requiere `rut` y `motivo` no `nil`. Envía sólo esas claves. Modifica los datos
personales del cliente identificado. Las validaciones locales anteriores lanzan
`ArgumentError`. Los specs `client_payload_spec.rb` y `prospect_payload_spec.rb`
son offline y no ejecutan mutaciones reales.

---

### 4.13 `Mobysuite::GC2::Firm` — [firm.rb](lib/mobysuite/gc2/firm.rb)

#### `accept(data)`
`POST integrations/digitalSignatureConfirmation`

**Clave principal:** `portfolio_id`. Opcionales: `members`, `is_autorized`, `is_promise`, `url_signed_document`.

---

### 4.14 `Mobysuite::GC2::Deed` — [deed.rb](lib/mobysuite/gc2/deed.rb)

#### `delivery_date(payload)`
`POST integrations/deed/process/delivery-date`

**Claves:** `id_erp` (→ `idsErp`), `date` (→ `fecha`).

---

### 4.15 `Mobysuite::GC2::Sso` — [sso.rb](lib/mobysuite/gc2/sso.rb)

Autentica usuarios mediante OAuth `password` y valida los tokens obtenidos
mediante introspección RFC 7662.

No recibe `domain`. Su constructor es:

```ruby
Mobysuite::GC2::Sso.new(client_id = nil, client_secret = nil)
```

Las credenciales se leen desde `MOBYSUITE_GC2_CLIENT_ID` y
`MOBYSUITE_GC2_CLIENT_SECRET`; si no existen, se utilizan los argumentos del
constructor. El secreto y el valor de Basic Auth no se exponen como métodos
públicos.

Las URLs se seleccionan automáticamente mediante `Rails.env`. Fuera de Rails
se consulta `RAILS_ENV`, luego `RACK_ENV`, y se usa producción por defecto.

| Ambiente | Login | Introspección |
|----------|-------|----------------|
| `development`, `test` | `https://sso-test.mobysuite.com/oauth/token` | `https://sso-test.mobysuite.com/oauth/introspect` |
| cualquier otro | `https://sso.mobysuite.com/oauth/token` | `https://sso.mobysuite.com/oauth/introspect` |

#### `login(data)` / `authenticate(data)`

Ejecuta el login con grant `password`. `authenticate` es un alias de `login`.

**Claves:** `customer`, `username`, `password`.

Devuelve la respuesta normalizada:

```ruby
{ response: true, body: <parsed_response> }
```

Si falla agrega `response_code`. El header `Mobysuite-Customer` recibe
`customer`; `Authorization` contiene el Basic Auth construido con las
credenciales OAuth.

#### `validate_token(token, customer)`

Envía el token como formulario al endpoint de introspección, junto con el
header `Mobysuite-Customer`. Devuelve un
`Mobysuite::GC2::Sso::TokenIntrospector::Result` con:

- `active?`: indica si la respuesta fue exitosa y contiene `"active" => true`.
- `claims`: hash de claims, vacío cuando la validación falla.
- `error`: `nil` en éxito o uno de `empty_token`, `empty_customer`,
  `sso_not_configured`, `inactive_token`, `sso_timeout` o `sso_unreachable`.

Flujo de uso:

```ruby
sso = Mobysuite::GC2::Sso.new
login = sso.login(
  customer: "app",
  username: "usuario",
  password: "password"
)

if login[:response]
  token = login[:body]["access_token"] || login[:body]["accessToken"]
  validation = sso.validate_token(token, "app")
  claims = validation.claims if validation.active?
end
```

---

### 4.16 `Mobysuite::GC2::MetadataTimeline` — [metadata_timeline.rb](lib/mobysuite/gc2/metadata_timeline.rb)

- `create(data)`: `POST integrations/metadata-timeline`. Requiere exactamente uno de
  `event_id` (→ `eventId`) o `rut_customer` (→ `rutCustomer`), y `metadata_timeline`
  (→ `metadataTimeline`, string JSON; Hash/Array se serializan automáticamente).
  Opcionales: `project_id`, `title`, `subtitle`, `source`, `hide`, `metadata_timeline_date`.
  Los dos últimos se envían como `hide` y `metadataTimelineDate`.
- `list(data = {})`: `GET integrations/metadata-timeline`. Requiere al menos uno de
  `event_id` o `customer_rut` (→ `customerRut`). Opcional: `sort` (`asc`/`desc`).
  La query se codifica mediante `URI.encode_www_form`, sin body GET.
- `change_visibility(data)`: `PATCH integrations/metadata-timeline/<id>`.
  Requiere `id` y `hidden` booleano. Opcional: `user_name` (→ `userName`).

Los requisitos anteriores se validan con `ArgumentError`. Los specs de esta clase
usan transporte simulado y no crean entradas reales. El contrato proviene de la
colección Postman aportada; el comportamiento del backend no se ha validado en vivo.

---

## 5. Patrón de uso típico

```ruby
require 'mobysuite'

# 1) instanciar (auth automática)
asset = Mobysuite::GC2::Asset.new("try")
quote = Mobysuite::GC2::Quote.new("try")

# 2) llamar al endpoint
assets_resp = asset.list(project_id: 5)
return unless assets_resp[:response]

available = assets_resp[:body].select do |a|
  a["assetType"]["isPrimary"] && a["status"] == "DISPONIBLE"
end
sample = available.sample

# 3) crear cotización
quote_resp = quote.create(
  rut: "14603229-k", fName: "Pepe", lName: "Cuenca",
  email: "pepe@cuenca.com", phone: "+56986565633",
  source: "COTIZADOR WEB", contact: "COTIZADOR WEB",
  project_id: 5, assets: [{ id: sample["id"] }]
)

if quote_resp[:response]
  puts "OK: #{quote_resp[:body]}"
else
  puts "Error #{quote_resp[:response_code]}: #{quote_resp[:body]}"
end
```

---

## 6. Manejo de errores

- Para respuestas HTTP recibidas, `set_sender` devuelve un hash. Validar `result[:response]` antes de usar `result[:body]`.
- En `401` la gema intenta reautenticarse (`auth(1)`) automáticamente; igual devuelve `response: false` para esa llamada — el caller decide si reintentar.
- Errores durante la autenticación se rescatan y se devuelven como `{ token: nil, response: false, msg: <exception> }`.
- Errores de red producidos por `set_sender` no se rescatan en esa capa y pueden propagarse como excepciones.
- `Payment#pay` lanza `ArgumentError` si no recibe exactamente uno entre `pay_id` y `pay_code`.
- `Payment#change_status` lanza `ArgumentError` si no recibe `id` ni `code`, o si falta `accounting_status`.
- `Payment#reverse_payments` lanza `ArgumentError` si no recibe exactamente uno entre `payment_ids` y `receipt_payment_ids`.

---

## 7. Cómo agregar un nuevo endpoint (para mantenimiento)

1. Crear `lib/mobysuite/gc2/<nombre>.rb` con clase que herede de `AuthorizationGc2`.
2. Definir constructor estándar (3 líneas — ver cualquier clase existente).
3. Implementar el método usando:
   - Hash de payload con claves camelCase para la API.
   - `payload.merge!(api_key: data[:snake_key]) unless data[:snake_key].nil?` para opcionales.
   - `set_sender("GET"|"POST"|"PUT", "integrations/<ruta>", payload)`.
4. Añadir `require "mobysuite/gc2/<nombre>"` en [lib/mobysuite.rb](lib/mobysuite.rb).
5. Crear `spec/<nombre>_spec.rb` siguiendo el patrón de los specs existentes (`Mobysuite::GC2::<Clase>.new("try")`).

Al modificar endpoints existentes:

- Mantener compatibilidad con las claves públicas actuales, incluso si mezclan estilos.
- No enviar dos identificadores mutuamente excluyentes en el mismo payload.
- Evitar mutar el hash recibido si no es necesario; algunos métodos antiguos sí lo hacen, pero no es una convención a replicar.
- Probar por separado el mapeo Ruby → API usando dobles de `set_sender` cuando no se necesite una llamada real.
- No incluir credenciales, tokens ni contenido de `.env` en código, fixtures, logs o commits.

---

## 8. Tests

```bash
# todos
rspec spec

# uno
rspec spec/client_spec.rb
```

Los specs apuntan al dominio `try` (entorno de pruebas público de Mobysuite). Requieren `MOBYSUITE_GC2_CLIENT_ID` / `MOBYSUITE_GC2_CLIENT_SECRET` válidos en `.env`.

`spec/sso_spec.rb` contiene una prueba real de login seguida de introspección.
Además de las credenciales OAuth, requiere `SSO_CUSTOMER`, `SSO_USERNAME` y
`SSO_PASSWORD`. No usa mocks para ese flujo: una contraseña incorrecta debe
hacer fallar el spec. Las URLs de SSO se determinan automáticamente por
ambiente y no se configuran mediante variables de entorno.

Como muchos specs construyen las clases normalmente, la autenticación ocurre en el `before` y las pruebas pueden depender de red y credenciales. Para probar sólo la construcción de un payload puede usarse `described_class.allocate` y una expectativa sobre `set_sender`, evitando autenticar.

---

## 9. Build & release

```bash
gem build mobysuite.gemspec    # genera mobysuite-<version>.gem
```

Bump de versión en [lib/mobysuite/version.rb](lib/mobysuite/version.rb).

Antes de publicar, verificar que el paquete sólo incluya los archivos previstos de `lib/` y `exe/` y que no incluya `.env`.
