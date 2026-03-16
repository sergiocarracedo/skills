# Home Assistant Safety Rules

This document defines when to ask for user confirmation before executing an action via the Home Assistant REST API.

---

## Decision Table

| Action                      | Endpoint                                | Requires Confirmation? | Reason                               |
| --------------------------- | --------------------------------------- | ---------------------- | ------------------------------------ |
| Check API health            | `GET /api/`                             | No                     | Read-only                            |
| Read config                 | `GET /api/config`                       | No                     | Read-only                            |
| List components             | `GET /api/components`                   | No                     | Read-only                            |
| List services               | `GET /api/services`                     | No                     | Read-only                            |
| List events                 | `GET /api/events`                       | No                     | Read-only                            |
| Read all states             | `GET /api/states`                       | No                     | Read-only                            |
| Read single state           | `GET /api/states/<entity_id>`           | No                     | Read-only                            |
| State history               | `GET /api/history/...`                  | No                     | Read-only                            |
| Logbook                     | `GET /api/logbook/...`                  | No                     | Read-only                            |
| Error log                   | `GET /api/error_log`                    | No                     | Read-only                            |
| Calendars                   | `GET /api/calendars`                    | No                     | Read-only                            |
| Calendar events             | `GET /api/calendars/<id>?...`           | No                     | Read-only                            |
| Camera proxy                | `GET /api/camera_proxy/<id>`            | No                     | Read-only                            |
| Call service (state change) | `POST /api/services/<domain>/<service>` | **No**                 | Normal device control                |
| Set state representation    | `POST /api/states/<entity_id>`          | No                     | Does not affect real device          |
| Fire event                  | `POST /api/events/<event_type>`         | No                     | Normal automation trigger            |
| Render template             | `POST /api/template`                    | No                     | Read-equivalent                      |
| Handle intent               | `POST /api/intent/handle`               | No                     | Normal intent execution              |
| **Validate config**         | `POST /api/config/core/check_config`    | **YES**                | Modifies/validates HA config files   |
| **Delete entity state**     | `DELETE /api/states/<entity_id>`        | **YES**                | Irreversible, removes entity from HA |

---

## Confirmation Protocol

When confirmation is required, follow this exact pattern before executing:

1. **State the operation clearly** — describe what will happen in plain language.
2. **Show the exact entity or resource** being affected.
3. **Warn about irreversibility** where applicable.
4. **Wait for explicit "yes"** from the user before proceeding.
5. If the user says no (or anything ambiguous), **abort and confirm cancellation**.

### Example — Delete confirmation prompt

```
I'm about to permanently delete the entity state for:
  sensor.old_temperature

This is irreversible and will remove it from Home Assistant.
Do you want to proceed? (yes/no)
```

### Example — Config check confirmation prompt

```
I'm about to trigger a validation check of your configuration.yaml.
This is a safe read-validate operation but touches the HA configuration subsystem.
Do you want to proceed? (yes/no)
```

---

## Extended Safety Notes

### Service calls that modify configuration

Some service calls (e.g. `config.*`, `automation.reload`, `script.reload`, `homeassistant.restart`, `homeassistant.stop`) can make significant system-level changes. Apply judgment:

| Service                 | Risk                         | Recommended action       |
| ----------------------- | ---------------------------- | ------------------------ |
| `homeassistant.restart` | High — restarts HA           | Ask for confirmation     |
| `homeassistant.stop`    | High — stops HA              | Ask for confirmation     |
| `automation.reload`     | Medium — reloads automations | Ask for confirmation     |
| `script.reload`         | Medium — reloads scripts     | Ask for confirmation     |
| `config.core.update`    | High — modifies config       | Ask for confirmation     |
| All other service calls | Low                          | No confirmation required |

### Bulk operations

If a request would affect multiple entities at once (e.g. "turn off all lights"), summarize the full list of entities that will be affected and let the user confirm the scope before executing.

---

## Script Safety Flag

The `ha_rest.sh` script enforces safety for destructive operations via the `--confirm` flag:

```bash
# This will FAIL — missing --confirm
ha_rest.sh delete-state sensor.old_temp

# This will SUCCEED
ha_rest.sh delete-state sensor.old_temp --confirm
```

Always pass `--confirm` **only after** the user has explicitly confirmed the action.
