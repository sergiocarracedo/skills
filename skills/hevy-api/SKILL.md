---
name: hevy-api
description: Interact with the Hevy fitness API to fetch workouts, workout events, routines, folders, templates, and exercise history, and to run training progress analysis. Requires HEVY_API_KEY. Use when the user asks to analyze training history, inspect recent workouts, track exercise progression, or manage routines/folders/templates.
metadata:
  tags: hevy, workout, fitness, api
---

# Hevy API Skill

This skill provides full access to the Hevy fitness tracking API.

## Prerequisites

This skill requires a Hevy API key environment variable:

```
export HEVY_API_KEY=your-api-key-here
```

### Getting an API Key

If the user does not have an API key, ask the user to provide it using `export HEVY_API_KEY=your-api-key-here`.

## Decision Workflow

Use this quick routing before running commands:

| User intent                    | Primary command                           | Fallback / follow-up                                                                           |
| ------------------------------ | ----------------------------------------- | ---------------------------------------------------------------------------------------------- |
| "What did I train recently?"   | `fetch-workouts.ts --days=N --limit=N`    | If keeping local cache synced over time, switch to `fetch-workout-events.ts --since=<ISO8601>` |
| "How many workouts do I have?" | `fetch-workout-count.ts`                  | If count changed unexpectedly, run `fetch-workouts.ts` to inspect latest records               |
| "Show exercise progress"       | `analyze-progress.ts --exercise="..."`    | If exercise name is ambiguous, resolve template first with `fetch-exercise-templates.ts`       |
| "What should I change?"        | `suggest-updates.ts`                      | If goals are defined, also run `check-goal-progress.ts`                                        |
| "Create/update my routine"     | `create-routine.ts` / `update-routine.ts` | Verify IDs with `fetch-routines.ts` and `fetch-exercise-templates.ts` before write operations  |

### Failure Fallback Matrix

| If this fails                                                       | Try this next                                                                                              | Reason                                                                   |
| ------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| `fetch-workouts.ts` times out on large windows                      | Reduce `--days` and `--limit`, then iterate by chunks                                                      | Smaller windows reduce payload size and retry risk                       |
| `analyze-progress.ts --exercise="..."` returns no useful series     | Resolve template via `fetch-exercise-templates.ts`, then use `fetch-exercise-history.ts --id=<templateId>` | Name matching may be ambiguous; template IDs are authoritative           |
| `fetch-workout-events.ts --since=<ISO8601>` returns unexpected gaps | Backfill with `fetch-workouts.ts --days=N` for the suspected gap period                                    | Event windows can miss old local-cache states if sync anchors were wrong |
| `update-routine.ts` validation fails                                | Fetch current routine, patch minimal fields, retry with complete valid JSON                                | Full routine payloads are strict and easy to break with partial edits    |

### Advanced Edge Cases

- If an exercise name matches multiple templates, choose by exact title + exercise type, then confirm with the user before analysis.
- If local cache freshness is unknown, prefer one bounded `fetch-workouts.ts --days=N` backfill before resuming `fetch-workout-events.ts` incremental sync.
- If comparing progress across deload periods, segment analysis by date windows instead of treating the full period as one continuous trend.

## Reference Loading

- Load `references/HEVY-API.md` when you need endpoint-level request/response details, enum values, or pagination behavior.
- Do not load `references/HEVY-API.md` for routine script execution where command usage in this file is sufficient.

## Available Scripts

All scripts are TypeScript and should be run with `npx tsx` from the project root.

Canonical path format from repository root:

```bash
npx tsx skills/hevy-api/scripts/<script-name>.ts [...args]
```

---

### Workouts

#### Fetch Workouts

```bash
npx tsx skills/hevy-api/scripts/fetch-workouts.ts [--days=N] [--limit=N]
```

Fetches recent workouts with full exercise and set data.

- `--days=N`: Workouts from last N days (default: 30)
- `--limit=N`: Max workouts to return (default: 50)

Saves to `data/workouts.json` and outputs JSON array.

#### Fetch Workout Count

```bash
npx tsx skills/hevy-api/scripts/fetch-workout-count.ts
```

Returns the total number of workouts on the account: `{ "workout_count": 42 }`.

#### Fetch Workout Events

```bash
npx tsx skills/hevy-api/scripts/fetch-workout-events.ts [--since=<ISO8601>]
```

Returns paginated workout events (updates or deletes) since a given date.
Use to keep a local cache up to date without re-fetching all workouts.

- `--since`: ISO 8601 date (default: `1970-01-01T00:00:00Z`)

Returns a JSON array of events, each with `type: "updated" | "deleted"` and either a full workout object or `{ id, deleted_at }`.

---

### Users

#### Fetch User Info

```bash
npx tsx skills/hevy-api/scripts/fetch-user-info.ts
```

Returns the authenticated user's profile: `{ id, name, url }`.

---

### Routines

#### Fetch Routines (all)

```bash
npx tsx skills/hevy-api/scripts/fetch-routines.ts
```

Fetches all user routines with full exercise and set data. Saves to `data/routines.json`.

#### Fetch Routine (single)

```bash
npx tsx skills/hevy-api/scripts/fetch-routine.ts --id=<routineId>
```

Fetches a single routine by ID.

#### Create Routine

```bash
npx tsx skills/hevy-api/scripts/create-routine.ts --routine=<json>
```

Creates a new routine via `POST /routines`. The `--routine` JSON must include:

- `title` (required)
- `folder_id` (optional integer)
- `notes` (optional)
- `exercises[]` — each with `exercise_template_id`, `rest_seconds`, `notes`, `sets[]`
- Each set: `type`, `weight_kg`, `reps`, `distance_meters`, `duration_seconds`, `custom_metric`, `rep_range: { start, end }`

Returns the created routine.

#### Update Routine

```bash
npx tsx skills/hevy-api/scripts/update-routine.ts --id=<routineId> --routine=<json>
```

Replaces an existing routine via `PUT /routines/{id}`. Same JSON shape as Create Routine.

- `--id`: Routine ID (from Fetch Routines)
- `--routine`: Full routine JSON

Returns the updated routine.

---

### Exercise Templates

#### Fetch Exercise Templates (all or single)

```bash
# All templates (cached to data/exercise_templates.json)
npx tsx skills/hevy-api/scripts/fetch-exercise-templates.ts

# Single template by ID
npx tsx skills/hevy-api/scripts/fetch-exercise-templates.ts --id=<templateId>
```

Lists available exercise templates (built-in + custom). Use to look up `exercise_template_id` values when building routines.

- `pageSize` is 100 per page (max allowed), so most accounts fetch in 1-2 pages.

Each template: `{ id, title, type, primary_muscle_group, secondary_muscle_groups, is_custom }`.

#### Create Custom Exercise Template

```bash
npx tsx skills/hevy-api/scripts/create-exercise-template.ts --exercise=<json>
```

Creates a new custom exercise template via `POST /exercise_templates`. The `--exercise` JSON:

- `title` (required)
- `exercise_type`: one of `weight_reps`, `bodyweight_reps`, `weighted_bodyweight`, `assisted_bodyweight`, `duration`, `distance_duration`, `weight_distance`, `weight_duration`
- `equipment_category`: `barbell`, `dumbbell`, `cable`, `machine`, `smith_machine`, `ez_bar`, `trap_bar`, `kettlebell`, `plate`, `resistance_band`, `suspension`, `other`, `none`
- `muscle_group`: primary muscle group
- `other_muscles`: array of secondary muscle groups

Returns `{ id: <newId> }`.

---

### Routine Folders

#### Fetch Routine Folders (all or single)

```bash
# All folders (cached to data/routine_folders.json)
npx tsx skills/hevy-api/scripts/fetch-routine-folders.ts

# Single folder by ID
npx tsx skills/hevy-api/scripts/fetch-routine-folders.ts --id=<folderId>
```

Lists routine folders. Each folder: `{ id, index, title, updated_at, created_at }`.

#### Create Routine Folder

```bash
npx tsx skills/hevy-api/scripts/create-routine-folder.ts --title="Folder Name"
```

Creates a new routine folder at index 0 (all others shift). Returns the created folder.

---

### Exercise History

#### Fetch Exercise History

```bash
npx tsx skills/hevy-api/scripts/fetch-exercise-history.ts --id=<exerciseTemplateId> [--start=<ISO8601>] [--end=<ISO8601>]
```

Fetches all historical sets logged for a specific exercise (by template ID).

- `--id`: Exercise template ID (required — get from `fetch-exercise-templates.ts`)
- `--start`: Filter from date (e.g. `2024-01-01T00:00:00Z`)
- `--end`: Filter to date (e.g. `2024-12-31T23:59:59Z`)

Returns a JSON array of entries: `{ workout_id, workout_title, workout_start_time, workout_end_time, exercise_template_id, weight_kg, reps, distance_meters, duration_seconds, rpe, custom_metric, set_type }`.

---

### Analysis

#### Analyze Progress

```bash
npx tsx skills/hevy-api/scripts/analyze-progress.ts --exercise="Exercise Name"
```

Analyzes progress for a specific exercise over time. Returns volume trends, weight progression, rep improvements, and estimated 1RM changes (Brzycki formula).

#### Check Goal Progress

```bash
npx tsx skills/hevy-api/scripts/check-goal-progress.ts
```

Compares recent workout performance against goals in `data/goals.md`. Returns progress percentage and recommendations.

#### Suggest Updates

```bash
npx tsx skills/hevy-api/scripts/suggest-updates.ts
```

Analyzes recent performance and suggests progressive overload, deload, or plateau-breaking changes.

---

## Safety Rules

Default policy:

- Read-only commands (`fetch-*`, `analyze-progress.ts`, `check-goal-progress.ts`, `suggest-updates.ts`) do not require confirmation.
- Mutating commands (`create-routine.ts`, `update-routine.ts`, `create-exercise-template.ts`, `create-routine-folder.ts`) require explicit user confirmation when they modify existing plans or create production-use templates.

For mutating operations, always follow inspect -> execute -> verify:

1. Inspect current state (fetch existing routines/templates/folders).
2. Execute write operation with explicit IDs and validated JSON.
3. Verify by re-fetching the affected entity.

NEVER:

- NEVER run `update-routine.ts` without fetching and confirming the target routine ID first.
- NEVER infer `exercise_template_id` from names; resolve it from `fetch-exercise-templates.ts` output.
- NEVER perform bulk routine/template creation from guessed payloads; validate required fields first.
- NEVER overwrite an entire routine when only a small edit is needed; fetch first and patch intentionally.

---

## Output Format

All scripts output JSON to stdout. Parse the output to use in recommendations.

## Error Handling

Scripts exit with code 1 and print error JSON if:

- API key is missing
- API request fails
- Invalid parameters provided

## API Reference

See [references/HEVY-API.md](references/HEVY-API.md) for full API documentation.
