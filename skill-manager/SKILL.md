---
name: skill-manager
description: >
  MUST USE whenever the user asks to install, download, import, update, maintain,
  move, reorganize, deduplicate, archive, or remove a Codex skill. It enforces
  archive-first intake, read-only inspection, decomposition, one curated mainline
  entry, registry updates, and junction verification. Do not auto-promote,
  delete, overwrite, or push changes without explicit user authorization.
---

# Skill Manager

这是 Skill 的入库管理器，不是普通的安装器。每次处理 Skill 都必须先执行本流程，哪怕来源是 Git、下载包、已有目录或临时试验。

## 不可变规则

1. 先归档原始包，再阅读和拆解。原始包不可作为主线 Skill 直接触发。
2. 先阅读 `C:\Users\HUAWEI\Vault\猥琐凡人的仓库\00-Meta\Skill目录管理规则.md`，再进行任何安装或维护。
3. 主线源目录是 `C:\Users\HUAWEI\.codex\skills`；原始包放在 `C:\Users\HUAWEI\.codex\skill-archive`；处理中间态放在 `C:\Users\HUAWEI\.codex\skill-staging`。
4. `.agents\skills` 和 Vault 内的 `.agents\skills` 只允许使用指向 `.codex\skills` 的 junction，不复制完整 Skill。
5. 状态“转正”、删除、覆盖、迁移和 Git push 都由用户决定。Skill 只能提出候选结果和风险，不得自行完成这些高风险状态变化。
6. 不把 Obsidian 配置、插件配置、原始下载包或凭据放入 Vault 云同步范围；敏感配置只记录路径和处理建议，不读取、不复制、不提交。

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

- Git 仓库只保存 Skill 源码、规则、扫描脚本和无敏感信息的注册说明。
- `skill-archive/`、`skill-staging/`、`.env`、凭据、Obsidian `.obsidian` 配置和第三方插件配置默认不入 Git，也不进入 Obsidian 云同步。
- `git add/commit` 前先检查 `git status` 和忽略规则；`git push` 必须单独获得用户明确授权。

## 完成报告

报告四项：原始包归档位置、拆解出的候选与去重结论、实际进入主线的入口和资源、验证结果及仍需用户决定的事项。不能把“已归档”“已入库”“已转正”混为一谈。
