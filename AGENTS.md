# AGENTS.md

Guidance for coding agents working in this repository.

## Repository Overview

This repository contains reusable, agent-agnostic skills.

Each skill is a self-contained package of:

- a `SKILL.md` instruction file,
- optional executable scripts,
- and optional reference material.

These skills are designed for any coding agent that can load structured skill instructions.

## Current Layout

```text
skills/
  hevy-api/
    SKILL.md
    scripts/
    references/
  home-assistant-api/
    SKILL.md
    scripts/
    references/
```

## Creating a New Skill

### Directory and File Conventions

- Skill directory name: `kebab-case`
- Required file: `SKILL.md` (uppercase, exact name)
- Optional folders: `scripts/`, `references/`
- Script names: `kebab-case` and executable

Recommended structure:

```text
skills/
  <skill-name>/
    SKILL.md
    scripts/
      <script-name>.sh
    references/
      <topic>.md
```

### SKILL.md Frontmatter

Use YAML frontmatter at the top:

```yaml
---
name: <skill-name>
description: <when this skill should be used, including clear trigger phrases>
metadata:
  tags: <comma-separated tags>
---
```

### SKILL.md Content Expectations

Keep instructions actionable and concise. Prefer this flow:

1. What the skill does
2. Required setup and environment variables
3. Core workflow the agent should follow
4. Script command reference with examples
5. Output expectations and error handling
6. Safety rules for risky/destructive operations

## Best Practices for Agent Efficiency

- Keep `SKILL.md` focused; move long docs into `references/`
- Use specific trigger-oriented descriptions in frontmatter
- Prefer calling scripts for heavy logic instead of embedding large instructions
- Include exact command examples agents can run directly
- Document required env vars early and clearly

## Script Guidelines

- Use a clear shebang (`#!/bin/bash` or runtime-specific equivalent)
- Fail fast (`set -euo pipefail` for shell scripts)
- Print human progress/status to stderr when useful
- Print machine-readable output to stdout when possible (JSON preferred)
- Return non-zero exit codes on failure
- Handle missing env vars with explicit error messages

## Safety and Confirmation

If an operation is destructive or can alter critical system state:

- require explicit user confirmation,
- scope the exact entities/resources affected,
- and verify the result after execution.

For non-destructive operations, default to inspect -> execute -> verify -> summarize.

## Validation Checklist for New Skills

- `SKILL.md` has valid frontmatter
- all command examples are runnable
- scripts have executable permissions
- env var requirements are documented
- references are linked and accurate
- safety notes exist for risky commands
- Use the skill agent-toolkit/skill-judge to evaluate it, if it not present ask the user to install it: `npx skills add https://github.com/softaworks/agent-toolkit --skill skill-judge`

## Maintainer

Sergio Carracedo <hi@sergiocarracedo.es>
