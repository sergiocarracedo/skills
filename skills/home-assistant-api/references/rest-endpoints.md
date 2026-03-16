# Home Assistant REST API — Endpoint Reference

All requests require:

- Header: `Authorization: Bearer <HA_TOKEN>`
- Header: `Content-Type: application/json`
- Base URL: `http://<HA_HOST>:8123`

---

## Read Endpoints (GET)

### Health check

```
GET /api/
```

Response: `{"message": "API running."}`

---

### Current configuration

```
GET /api/config
```

Returns: location, unit system, version, loaded components, config directory.

---

### Loaded components

```
GET /api/components
```

Returns: flat array of component name strings.

---

### Available services

```
GET /api/services
```

Returns: array of `{domain, services[]}` objects.  
Use to discover valid `domain`/`service` combinations before calling.

---

### Registered events

```
GET /api/events
```

Returns: array of `{event, listener_count}` objects.

---

### All entity states

```
GET /api/states
```

Returns: array of state objects `{entity_id, state, attributes, last_changed, last_updated}`.  
Can be large — prefer `GET /api/states/<entity_id>` for a single entity.

---

### Single entity state

```
GET /api/states/<entity_id>
```

Returns 404 if entity not found.

Example:

```
GET /api/states/light.living_room
```

---

### State history

```
GET /api/history/period[/<start_timestamp>]?filter_entity_id=<entity_ids>
```

Required param: `filter_entity_id` (comma-separated entity IDs)  
Optional params:

- `end_time=<ISO8601>` — end of the period (URL-encoded)
- `minimal_response` — return only `last_changed` + `state` for intermediate entries (faster)
- `no_attributes` — skip attributes from DB (faster)
- `significant_changes_only`

Timestamp format: `YYYY-MM-DDThh:mm:ssTZD`

Example:

```
GET /api/history/period/2024-01-01T00:00:00+00:00?filter_entity_id=sensor.temperature&minimal_response
```

---

### Logbook entries

```
GET /api/logbook[/<start_timestamp>]
```

Optional params:

- `entity=<entity_id>`
- `end_time=<ISO8601>` (URL-encoded)

---

### Calendar entities

```
GET /api/calendars
```

Returns: `[{entity_id, name}]`

---

### Calendar events

```
GET /api/calendars/<calendar_entity_id>?start=<ISO8601>&end=<ISO8601>
```

Returns events in range. Each event has `summary`, `start`, `end` (with either `date` or `dateTime`), and optional `description`/`location`.

---

### Error log

```
GET /api/error_log
```

Returns: plain text (not JSON), current session error log.

---

### Camera proxy (image)

```
GET /api/camera_proxy/<camera_entity_id>
```

Returns: raw image binary. Use `-o image.jpg` with curl.

---

## Write Endpoints (POST) — No Confirmation Required

### Call a service

```
POST /api/services/<domain>/<service>
Body: {"entity_id": "light.living_room", ...}
```

Returns: list of state objects that changed during execution.

Common examples:

```
# Turn light on
POST /api/services/light/turn_on
{"entity_id": "light.kitchen", "brightness": 200}

# Turn switch off
POST /api/services/switch/turn_off
{"entity_id": "switch.fan"}

# Run a script
POST /api/services/script/turn_on
{"entity_id": "script.morning_routine"}

# Lock a lock
POST /api/services/lock/lock
{"entity_id": "lock.front_door"}

# Set cover position
POST /api/services/cover/set_cover_position
{"entity_id": "cover.blinds", "position": 50}
```

### Call a service (with response data)

```
POST /api/services/<domain>/<service>?return_response
```

Returns: `{changed_states: [...], service_response: {...}}`  
Only use when the service is documented as returning data (e.g. `weather.get_forecasts`).  
Returns 400 if misused.

---

### Set entity state (representation only)

```
POST /api/states/<entity_id>
Body: {"state": "on", "attributes": {"friendly_name": "My sensor"}}
```

**Important:** This sets the HA internal state representation only. It does NOT communicate with the physical device. Use `POST /api/services/<domain>/<service>` to actually control devices.  
Returns 200 if entity existed, 201 if created.

---

### Fire an event

```
POST /api/events/<event_type>
Body: {} (optional event_data)
```

Returns: `{"message": "Event <event_type> fired."}`

---

### Render a template

```
POST /api/template
Body: {"template": "It is {{ now() }}!"}
```

Returns: plain text rendered output.  
Useful for computing derived values, checking entity states with Jinja2 logic.

---

### Handle an intent

```
POST /api/intent/handle
Body: {"name": "SetTimer", "data": {"seconds": "30"}}
```

Requires `intent:` in `configuration.yaml`.

---

## Write Endpoints — REQUIRE CONFIRMATION

### Validate configuration

```
POST /api/config/core/check_config
Body: {}
```

Triggers a check of `configuration.yaml`. Requires `config` integration enabled.  
Response on success: `{"errors": null, "result": "valid"}`  
Response on failure: `{"errors": "...", "result": "invalid"}`

**Safety:** Always ask user for explicit confirmation before calling this endpoint.

---

### Delete an entity state

```
DELETE /api/states/<entity_id>
```

Permanently removes the state entry for the entity.

**Safety:** Always ask user for explicit confirmation, show the entity_id, and warn this is irreversible before executing.
