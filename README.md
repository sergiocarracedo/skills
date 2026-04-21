# Agent Skills

A collection of reusable skills for coding agents.

Skills are packaged instructions, scripts, and references that extend what an agent can do while keeping prompts focused and repeatable.

This repository is agent-agnostic: skills are written to work with any coding agent that supports loading skill-style instructions (not just Claude).

## Available Skills

### hevy-api

Interact with the Hevy fitness API to fetch workouts, routines, templates, and progress insights.

**Use when:**

- You want to analyze workout history
- You need to inspect or manage routines/folders
- You want exercise-level progress summaries

### home-assistant-api

Interact with a Home Assistant instance through its REST API for state reads, service calls, templates, and history queries.

**Use when:**

- You want to check sensors, entities, or service availability
- You need to control devices (lights, switches, covers, etc.)
- You want safe, scriptable Home Assistant automations and diagnostics

### pterm-go-cli

Build and improve Go CLI output and interactive terminal input using PTerm.

**Use when:**

- You want to beautify Go terminal output with sections, headers, tables, trees, or boxes
- You need progress feedback with spinners, progress bars, or live-updating terminal areas
- You want interactive prompts in Go CLIs (confirm, select, multiselect, text input)

## Repository Structure

Each skill lives under `skills/<skill-name>/` and typically includes:

- `SKILL.md` - skill definition, usage rules, and workflows
- `scripts/` - helper scripts used by the skill
- `references/` - supporting docs and API notes

## Installing Skills

Copy any skill directory into your agent's local skills folder, or point your agent tooling to this repository.

Because agents differ, install paths vary by tool. The portable approach is:

1. Clone this repository.
2. Copy `skills/<skill-name>` into your agent's configured skills directory.
3. Restart/reload the agent so it can discover the new skill.

### Install with skills.sh CLI

You can also install directly with the [skills.sh](https://skills.sh/) CLI.

Install a single skill globally:

```bash
npx skills add sergiocarracedo/skills -g --skill hevy-api -y
npx skills add sergiocarracedo/skills -g --skill home-assistant-api -y
```

Install all skills globally:

```bash
npx skills add sergiocarracedo/skills -g --all
```

## Author

Sergio Carracedo <hi@sergiocarracedo.es>

## License

MIT
