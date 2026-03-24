# Swift 5.x → Swift 6+ Migration (Agent Skill)

This repository contains an **Agent Skills** bundle designed for **Codex CLI** and other agents implementing the **open Agent Skills standard**.

- Skill directory: `swift-5-to-6-migration/`
- Primary workflow: incremental migration from **.x** toolchains and Xcode **26.x** era settings).

## Install (Codex CLI)

### Option A — Repo-scoped
Copy the skill folder into your repo:

```bash
mkdir -p .agents/skills
cp -R swift-5-to-6-migration .agents/skills/
```

### Option B — User-scoped
Copy the skill folder into your user skills directory:

```bash
mkdir -p ~/.agents/skills
cp -R swift-5-to-6-migration ~/.agents/skills/
```

## Use

In Codex CLI, invoke explicitly:

- Type `$` and select `swift-5-to-6-migration`, or include it in your prompt as `$swift-5-to-6-migration`.

## Contents

- `swift-5-to-6-migration/SKILL.md` — the step-by-step runbook
- `swift-5-to-6-migration/scripts/` — optional helper scripts (toolchain probe, Xcode settings inspection, SwiftPM manifest probe)
- `swift-5-to-6-migration/references/` — validated background material and fix patterns
- `swift-5-to-6-migration/assets/` — xcconfig and templates

## License

MIT. See `LICENSE`.
