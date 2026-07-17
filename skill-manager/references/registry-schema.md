# Skill Registry Schema

`C:\Users\HUAWEI\.codex\skill-registry.yaml` is an index, not a second Skill directory. It must not contain secrets or copied plugin configuration.

```yaml
skills:
  - name: skill-manager
    scope: mainline
    class: standards
    status: existing
    entrypoint: C:\Users\HUAWEI\.codex\skills\skill-manager\SKILL.md
    source_archive: C:\Users\HUAWEI\.codex\skill-archive\skill-manager\<version-or-date>
    aliases: [skill intake, skill archive, skill installation management]
    dependencies: []
    resources:
      - C:\Users\HUAWEI\.codex\skills\skill-manager\scripts\inspect_skill_package.ps1
```

Allowed `scope` values are `mainline` and `vault-project-only`. Allowed `class` values are `standards`, `capabilities`, `workflows`, `connectors`, and `experimental`. `status` is descriptive only; changing it to another lifecycle state requires the user's decision. `source_archive` always points to the untouched source package or an explicit archive snapshot.
