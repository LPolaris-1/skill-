---
name: skill-manager
description: >
  MUST USE whenever the user asks to install, download, import, update, maintain,
  move, reorganize, deduplicate, archive, repair, or remove a Codex skill. It
  provides portable archive-first intake, read-only inspection, decomposition,
  user-controlled promotion, shared-dependency integration, rollback gates,
  registry updates, and junction/symlink verification. Do not auto-promote,
  delete, overwrite, or push unrelated changes.
---

# Skill Manager

Use this skill as the lifecycle manager for Codex skills. It is not a generic
installer: its purpose is to turn scattered downloads, duplicate capabilities,
and bundled tools into one understandable, reusable, and reversible skill
library.

## Portability contract

Never assume a particular user name, drive letter, Vault location, shell, or
Git remote. Resolve these values at runtime:

```text
CODEX_HOME       = $CODEX_HOME when set, otherwise the user's ~/.codex
SKILLS_ROOT      = CODEX_HOME/skills
ARCHIVE_ROOT     = CODEX_HOME/skill-archive
STAGING_ROOT     = CODEX_HOME/skill-staging
REGISTRY_FILE    = CODEX_HOME/skill-registry.yaml
TOOLS_ROOT       = CODEX_HOME/tools
OBSIDIAN_VAULT   = user-provided or environment-configured; optional
```

On Windows, use `$env:CODEX_HOME` and `$HOME`; on macOS/Linux, use
`${CODEX_HOME:-$HOME/.codex}`. PowerShell scripts in this package accept
explicit path parameters and derive the same defaults when parameters are
omitted. The management repository and Git remote are configuration, not
constants embedded in this skill.

The skill itself must be installed at `SKILLS_ROOT/<name>`. Personal and
project skill directories should contain only a junction (Windows) or symlink
(POSIX) to that canonical entry. Do not duplicate a complete skill tree.

## Non-negotiable principles

1. **Archive first** — preserve the untouched source package before inspecting
   or changing it; record source, version/date, SHA-256, and status.
2. **Read before execute** — inspect structure and metadata without running the
   package's business workflow.
3. **Decompose before promoting** — separate standards, capabilities,
   workflows, connectors, and reusable resources.
4. **One canonical entry** — merge duplicate triggers and keep only one
   triggerable mainline entry when boundaries are safely compatible.
5. **Shared tools by responsibility** — reusable wrappers, runtimes, config,
   and vendor packages belong under `TOOLS_ROOT/bin`, `runtimes`, `config`,
   and `packages`; credentials and cookies stay outside Git and sync folders.
6. **User controls lifecycle state** — no automatic keep, merge, promotion,
   deletion, overwrite, or status change.
7. **New path before old path removal** — establish and test a replacement,
   then switch references; retain the old implementation until regression passes.
8. **Normal use is the acceptance criterion** — integration must not reduce the
   original skill's triggers, dependencies, outputs, or key results.
9. **Local changes stay local** — only the management skill and explicitly
   allowed management documentation belong in its Git repository.

## Mandatory lifecycle

### 1. Archive

Create `ARCHIVE_ROOT/<skill-name>/<version-or-date>/`, preserve the original
file structure, and write metadata containing source, intake time, hash, and
excluded sensitive files. The archive is immutable and is the rollback source;
it is never the active triggerable skill.

### 2. Read-only inspection

Run `scripts/inspect_skill_package.ps1`. It reports nested `SKILL.md` files,
resources, runtimes, configuration-like files, sensitive candidates, and
duplicate names in the current mainline. Do not execute the package's business
workflow during this stage.

### 3. Decomposition review

Run `scripts/render_skill_review_report.ps1` and write the review to
`STAGING_ROOT/<skill-name>/review.md`. Explain each candidate's source, use,
trigger scope, dependencies, reusable resources, overlap, and risk. Present
these choices to the user:

```text
C1: keep
C2: merge:<existing-skill>
C3: resource-only
C4: archive-only
C5: reject
C6: pending
```

Missing or ambiguous choices remain `pending`. Before explicit user choices,
do not enter the mainline, merge, split, delete, overwrite, or promote.

### 4. Integrate and deduplicate

Classify package content as:

- `standards`: rules, quality gates, and authoring conventions;
- `capabilities`: stable single-purpose tools;
- `workflows`: complete real-task flows;
- `connectors`: external APIs, MCP servers, or platform adapters;
- `resources`: scripts, references, assets, templates, presets, examples, and modes.

Keep resources under the selected canonical skill or shared `TOOLS_ROOT` only
when they are reused by multiple skills. Do not turn a one-time success,
long prompt, template, or reference document into a triggerable skill.

### 5. Safe switch and rollback

Before changing a reference, record the old entrypoint, trigger boundary,
dependency versions, output contract, and minimal working example. Establish
the new `bin`, runtime, config, or package path first. Validate it, then change
the skill reference. If validation fails, restore the old reference and leave
the candidate `pending`. Never remove an old runtime, script, or resource in
the same step that creates its replacement.

### 6. Verification matrix

Run the original health check and a minimal regression test. At minimum verify:

- `SKILL.md` and entrypoint readability;
- canonical path plus junction/symlink target integrity;
- dependency imports and runtime version;
- shared binary/config resolution;
- return code and timeout behavior;
- output file existence and format;
- one representative key value or invariant;
- the original minimal example after integration.

For document/data skills, test the actual conversion or recalculation path, not
only syntax. For network skills, run the health/doctor command and report
channels that still require login or API configuration. Unverified integration
stays `pending`.

### 7. Registry and report

Update `REGISTRY_FILE` with `name`, `scope`, `class`, `status`, `entrypoint`,
`source_archive`, `aliases`, `dependencies`, and `resources`. Report separately
what was archived, inspected, decomposed, promoted, merged, kept as resources,
repaired locally, or left pending. Include old/new paths, commands, results,
remaining risks, and rollback location.

## Cross-platform script usage

Set an explicit home when needed:

```powershell
$env:CODEX_HOME = 'D:\CodexHome'
$skillManager = Join-Path $env:CODEX_HOME 'skills\skill-manager'
powershell -ExecutionPolicy Bypass -File (Join-Path $skillManager 'scripts\inspect_skill_package.ps1') `
  -PackagePath 'C:\path\to\archived-package' `
  -MainlinePath (Join-Path $env:CODEX_HOME 'skills')
```

The scripts use only built-in PowerShell/.NET facilities. PowerShell 7 is
recommended on every OS; Windows PowerShell 5.1 is supported on Windows.
`rearchive_existing_skills.ps1` discovers an optional Vault/project skills
root from `OBSIDIAN_VAULT` or the user's home directory, and accepts explicit
`-ProjectSkillsPath` when no conventional Vault exists.

## Synchronization boundary

The management repository may contain the manager skill, its references,
scripts, evals, README, and `.gitignore`. Do not commit other skills, local
registries, tools, runtimes, packages, archives, staging reports, credentials,
cookies, or third-party note-system configuration. Before a push, stage exact
paths, run `git diff --check`, and verify the diff contains only allowed
management files. Never force-push or rewrite history.
