---
name: skill-manager
description: >
  MUST USE whenever the user asks to install, download, import, update, maintain,
  move, reorganize, deduplicate, archive, or remove a Codex skill. It enforces
  archive-first intake, read-only inspection, decomposition, one curated mainline
  entry, registry updates, and junction verification. Do not auto-promote,
  delete, overwrite, or push unrelated changes. Management Skill changes follow
  the repository sync policy below.
---

# Skill Manager

这是 Skill 的入库管理器，不是普通的安装器。每次处理 Skill 都必须先执行本流程，哪怕来源是 Git、下载包、已有目录或临时试验。

## 不可变规则

1. 先归档原始包，再阅读和拆解。原始包不可作为主线 Skill 直接触发。
2. 先阅读 `C:\Users\HUAWEI\Vault\猥琐凡人的仓库\00-Meta\Skill目录管理规则.md`，再进行任何安装或维护。
3. 主线源目录是 `C:\Users\HUAWEI\.codex\skills`；原始包放在 `C:\Users\HUAWEI\.codex\skill-archive`；处理中间态放在 `C:\Users\HUAWEI\.codex\skill-staging`。
4. `.agents\skills` 和 Vault 内的 `.agents\skills` 只允许使用指向 `.codex\skills` 的 junction，不复制完整 Skill。
5. 状态“转正”、删除、覆盖和迁移都由用户决定。其他 Skill 的 Git push 仍需用户单独授权；管理 Skill 仓库遵守下方的用户长期同步授权，但不得夹带其他 Skill 或本地工具改动。
6. 不把 Obsidian 配置、插件配置、原始下载包或凭据放入 Vault 云同步范围；敏感配置只记录路径和处理建议，不读取、不复制、不提交。

## 共享工具、运行时和配置目录

Skill 本体仍然只放在 `C:\Users\HUAWEI\.codex\skills`。可被多个 Skill 调用的内容统一放在 `C:\Users\HUAWEI\.codex\tools`，按职责分层：

- `bin\`：稳定的统一入口脚本和命令包装器，例如 `soffice-convert.cmd`、`tool-doctor.cmd`。
- `runtimes\<name>\`：Python venv、Node 运行时或其他可执行环境；每个运行时单独命名，不放进 Skill 本体。
- `config\`：不含凭据的机器级配置，例如 mcporter、yt-dlp 的配置；密钥、cookies 和 token 放在受保护位置，不复制到这里或 Vault。
- `packages\<name>\`：下载的二进制包、外部源码或供应商资源；Skill 只通过 `bin\` 或明确的绝对路径调用。

Skill 的 `SKILL.md`、脚本和资源不得依赖某个临时下载目录、用户当前工作目录或 Skill 内偶然存在的 venv。每个共享依赖必须登记稳定路径、版本、入口和健康检查方式。

## 整合安全门禁

所有整合、迁移、去重和共享运行时改造都必须满足：不能降低原 Skill 的正常使用能力。

1. 改动前记录原 Skill 的入口、触发范围、依赖版本、输出格式和最小可运行样例；先归档原始包或旧运行时。
2. 先建立并验证新的共享路径，再修改 Skill 的引用；不得先删除旧 venv、旧脚本或旧资源。
3. 改动后运行原有健康检查和最小回归测试，至少验证入口可读、核心依赖可导入、返回码正常、输出契约和关键校验值不变。
4. 新路径验证失败时保留旧实现并回退引用；只有回归通过后，才允许移除旧运行时或重复资源。
5. 报告必须说明迁移前后路径、验证命令、结果和仍未验证的风险。未完成验证的整合一律保持 `pending`。

## 每次安装/维护的强制流程

### 1. 归档

为原始包建立稳定目录：`skill-archive/<skill-name>/<version-or-date>/`。保留原始文件结构，并记录来源、版本（未知则使用日期）、接收时间和哈希。不要修改原始包。

重新盘点已有安装时，运行 `scripts/rearchive_existing_skills.ps1`。它会跳过 `.system` 内置 Skill、只复制用户主线和 Vault 项目专用目录，并将敏感配置排除在归档之外。

### 2. 只读扫描

运行本 Skill 的 `scripts/inspect_skill_package.ps1`：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\inspect_skill_package.ps1 `
  -PackagePath "C:\path\to\archived-package" `
  -MainlinePath "C:\Users\HUAWEI\.codex\skills"
```

扫描只读取目录、入口文件头部和资源名；它会标出嵌套 `SKILL.md`、运行时目录、可能的配置/凭据文件和现有主线重复项。

### 3. 生成审核单并等待用户选择（强制门禁）

扫描后必须运行 `scripts/render_skill_review_report.ps1`，把审核单写入 `C:\Users\HUAWEI\.codex\skill-staging\<skill-name>\review.md`，并在回复中逐项解释候选内容。审核单至少包含：候选类型、来源入口、用途、触发场景、依赖、与现有 Skill 的重叠和风险。

给用户展示以下决策项，让用户逐项勾选或用同样格式回复：

```text
C1: keep
C2: merge:<已有skill名>
C3: resource-only
C4: archive-only
C5: reject
C6: pending
```

没有明确选择的候选项一律保持 `pending`。在用户选择前，禁止进入主线、合并、拆分、删除、覆盖或修改 `status`。这一步不是建议，而是每次安装和维护的必经审核门禁。

系统内置 Skill 优先于同名用户副本；当前 `skill-creator` 的 canonical 入口是 `.system\skill-creator\SKILL.md`，除非用户明确要求，不得重新安装同名用户版。

### 4. 拆解和去重

将包内内容分为：

- `standards`：规则、质量标准、Skill/MCP 编写规范；
- `capabilities`：单一边界清晰的稳定工具；
- `workflows`：面向真实任务的完整流程；
- `connectors`：外部 API、文档或平台连接器；
- `templates/presets/examples`：模板、参数预设和成功样例；
- `scripts/references/assets/modes`：执行资源，不单独伪装成主线 Skill。

把功能重复的入口合并为一个主线入口；把可复用资源保留在该入口下。若两个入口的触发范围、依赖或副作用不能安全合并，停在候选状态并报告差异。

### 5. 主线入库

只有整理后的候选才可进入 `.codex\skills\<name>`。主线入口必须有清晰的自然语言触发描述、适用/不适用边界、依赖和资源路径。不要把下载包原样复制进主线，也不要把长提示词、一次性成功产物或模板变成 Skill。

### 6. 注册和验证

更新 `C:\Users\HUAWEI\.codex\skill-registry.yaml`，至少记录 `name`、`class`、`status`、`entrypoint`、`source_archive`、`aliases`、`dependencies`、`resources`。验证入口存在、资源路径可读、主线无重复入口、junction 指向 `.codex\skills`，并确认 Vault 没有原始包和第三方配置副本。

## Git 和同步边界

- canonical Git 仓库是 `C:\Users\HUAWEI\Desktop\original\skill-manager-repo`，远端为 `origin`。
- Git 仓库只同步 `skill-manager/`、仓库根目录的 `README.md` 和 `.gitignore`。`registry/`、`tooling/`、其他 Skill、运行时、归档和 staging 均为本地内容，不得提交。
- `skill-archive/`、`skill-staging/`、`.env`、凭据、Obsidian `.obsidian` 配置和第三方插件配置默认不入 Git，也不进入 Obsidian 云同步。
- 管理 Skill 的 `SKILL.md`、`references/`、`scripts/` 或 `evals/` 每次发生有效改动并通过验证后，自动只暂存 `skill-manager/` 及必要的根目录说明文件，提交并 push 到 `origin`。这条规则来自用户的长期明确授权。
- 推送前必须运行 `git status --short`、`git diff --check`，确认暂存区不含其他 Skill、`registry/`、`tooling/`、归档、凭据或 Obsidian 配置；禁止 force push。
- 若工作区还有其他本地改动，使用精确路径暂存，不能为了推送管理 Skill 而清理、覆盖或提交这些改动。push 失败时保留本地提交并报告原因，不改写历史。
- 修改其他 Skill 时只在本地保存，不触发本仓库 commit 或 push。

## 完成报告

报告四项：原始包归档位置、拆解出的候选与去重结论、实际进入主线的入口和资源、验证结果及仍需用户决定的事项。不能把“已归档”“已入库”“已转正”混为一谈。
## Operational Integration Workflow (mandatory)

This procedure applies automatically whenever a skill is installed, migrated, repaired, integrated, deduplicated, or archived.

### Intake and archive first

1. Preserve the original download/package before reading or modifying it.
2. Record its source, version or intake date, archive path, SHA-256, and status.
3. Treat the archive as immutable and use it as the rollback source, never as a triggerable mainline skill.

### Read-only inspection and decomposition

Inspect without executing the business workflow. Separate the package into `standards`, `capabilities`, `workflows`, `connectors`, and `resources` (`scripts`, `references`, `assets`, `templates`, `presets`, `examples`, and `modes`). Identify duplicate triggers, overlapping capabilities, bundled runtimes, scattered configuration, external binaries, and dependencies that can be shared.

### User-controlled review before promotion

After inspection, automatically send the user a decomposition review containing each candidate's purpose, trigger scope, dependencies, reusable resources, overlap, and risk. No candidate enters the mainline until the user chooses:

```text
C1: keep
C2: merge:<existing-skill>
C3: resource-only
C4: archive-only
C5: reject
C6: pending
```

Absent or ambiguous choices remain `pending`. Never auto-promote, auto-merge, auto-delete, or auto-overwrite.

### Canonical integration and shared dependencies

Keep one canonical triggerable entry in `C:\Users\HUAWEI\.codex\skills\<name>`. Put reusable dependencies in:

```text
C:\Users\HUAWEI\.codex\tools\
├── bin\                 # stable wrappers and entrypoints
├── runtimes\<name>\     # named virtual environments or runtimes
├── config\              # machine-level configuration, never secrets in Git
└── packages\<name>\     # external binaries and vendor resources
```

Skills must call stable absolute paths or shared wrappers. Do not leave required tools, configuration, or runtimes scattered in temporary downloads, arbitrary skill folders, workspaces, or synced note folders. A skill-local runtime may remain only as a recorded migration exception until a validated shared replacement exists.

### Safe switch and rollback gate

1. Record the old entrypoint, dependencies, output contract, and minimal working example.
2. Establish and validate the new shared path before changing the skill reference.
3. Keep the old implementation until regression tests pass.
4. Switch the mainline only after validation; otherwise restore the old reference and mark the candidate `pending`.
5. Do not remove old runtimes, scripts, or resources in the same step as path creation or integration.

Every integration must preserve normal skill usability. If a shared tool is unavailable, fail clearly or fall back to the preserved old path; never silently produce a partial result.

### Required regression matrix

At minimum, verify entrypoint and `SKILL.md` readability, junction/source integrity, dependency imports and runtime version, shared binary/config resolution, return code and timeout behavior, output format and file existence, one representative key value or invariant, and the original minimal example. Document/data skills require an actual conversion or recalculation test; network skills require their health/doctor command with login/API gaps reported.

### Final status and synchronization

Report separately: archived, inspected, decomposed, promoted, merged, resource-only, locally repaired, and pending. State old/new paths, commands, results, risks, and rollback location. Only `skill-manager` and necessary management-repository documentation may be committed and pushed; other skills, shared runtimes, packages, archives, staging areas, credentials, and note-system configuration remain local. Never commit secrets, tokens, cookies, original bundles, or third-party configuration.
