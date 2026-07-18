# Codex Skill Manager

一个面向 Codex 的 Skill 生命周期管理器：把“下载一个 Skill”变成可归档、可审计、可拆解、可回滚、可持续维护的能力库建设流程。

本仓库只同步 `skill-manager` 本身及其必要说明。其他 Skill、机器上的工具链、运行时、注册表、归档包和 staging 报告保持本地。

## 它解决什么问题

Skill 很容易逐渐变成一堆重复入口、隐藏依赖和找不到的脚本：

- 下载包直接进入主线，无法回滚；
- 多个 Skill 重复实现同一功能，AI 不知道该选哪个；
- 模板、脚本、配置、运行时和外部二进制散落在不同目录；
- 用户不知道新 Skill 里面哪些部分值得保留；
- 迁移工具时旧路径被过早删除，导致原有 Skill 失效；
- 凭据、插件配置和原始包误进入 Git 或云同步目录。

Skill Manager 用一套强制流程处理这些问题：

```text
原始包
  ↓ 归档并记录哈希
只读扫描
  ↓ 识别入口、资源、依赖、重复和风险
拆解审核
  ↓ 用户选择保留/合并/归档
建立共享依赖
  ↓ 先验证新路径
主线切换
  ↓ 回归测试与注册表更新
可回滚的 Skill 库
```

## 核心功能

1. **Archive-first intake**：原始下载包先归档，保存来源、版本/日期、SHA-256 和元数据。
2. **Read-only inspection**：识别 `SKILL.md`、嵌套入口、脚本、引用、模板、运行时、配置候选和敏感文件名。
3. **Decomposition review**：把内容拆成标准、能力、工作流、连接器和可复用资源。
4. **Deduplication**：比较触发范围、依赖和副作用，优先合并重复能力，而不是增加入口。
5. **User-controlled promotion**：没有用户选择就保持 `pending`，不自动转正、覆盖、删除或合并。
6. **Shared dependency integration**：把跨 Skill 复用的命令、运行时、配置和二进制包放入统一工具树。
7. **Safe migration**：先建立和验证新路径，再切换 Skill；失败时保留旧实现并回滚。
8. **Regression gate**：验证入口、依赖、返回码、超时、输出格式和代表性关键值。
9. **Git boundary**：只同步管理 Skill，不把其他 Skill、凭据、归档、运行时或本机配置推入仓库。

## 设计理念

- **管理不是收集**：目标不是拥有更多 Skill，而是让每个入口都有清晰职责。
- **下载包不是主线 Skill**：原始材料必须先归档，再提炼为可维护能力。
- **Skill 是能力和流程，资源是资源**：脚本、模板、参考文档和一次性产物不应伪装成独立 Skill。
- **用户拥有转正权**：AI 可以拆解和提出建议，但不能替用户决定生命周期状态。
- **共享依赖优先稳定路径**：工具不应依赖临时目录、当前工作目录或某个 Skill 偶然携带的 venv。
- **正常使用优先于目录整洁**：任何整合都必须证明原有调用仍然有效。
- **可验证、可回滚**：没有回归测试的迁移只能算 `pending`。
- **本地状态与公开仓库分离**：仓库描述规则，机器保存状态和环境。

## 跨电脑兼容性

Skill Manager 不依赖特定用户名、盘符、Vault 或 Git 远端。路径通过以下约定解析：

```text
CODEX_HOME     = $CODEX_HOME；未设置时为用户的 ~/.codex
SKILLS_ROOT    = CODEX_HOME/skills
ARCHIVE_ROOT   = CODEX_HOME/skill-archive
STAGING_ROOT   = CODEX_HOME/skill-staging
REGISTRY_FILE  = CODEX_HOME/skill-registry.yaml
TOOLS_ROOT     = CODEX_HOME/tools
```

PowerShell 脚本接受显式路径参数；不传参数时使用上述默认值。推荐 PowerShell 7，可运行于 Windows、macOS 和 Linux；Windows PowerShell 5.1 也受支持。项目专用 Skill 目录可以通过 `OBSIDIAN_VAULT` 或 `-ProjectSkillsPath` 显式指定，不要求电脑上存在 Obsidian。

设置自定义 Skill 环境：

```powershell
$env:CODEX_HOME = 'D:\CodexHome'
$skillManager = Join-Path $env:CODEX_HOME 'skills\skill-manager'
```

## 安装

将仓库中的 `skill-manager/` 放入当前电脑的 `$CODEX_HOME/skills/skill-manager/`。在未设置 `CODEX_HOME` 时，使用用户主目录下的 `.codex/skills/skill-manager/`。

Windows PowerShell 示例：

```powershell
$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$target = Join-Path $codexHome 'skills\skill-manager'
New-Item -ItemType Directory -Force -Path $target | Out-Null
Copy-Item -Recurse -Force .\skill-manager\* $target
```

## 标准工作流

### 1. 归档

将原始包放入 `ARCHIVE_ROOT/<skill-name>/<version-or-date>/`，不修改归档内容。

### 2. 只读扫描

```powershell
powershell -ExecutionPolicy Bypass -File .\skill-manager\scripts\inspect_skill_package.ps1 `
  -PackagePath 'C:\path\to\archived-package' `
  -MainlinePath (Join-Path $codexHome 'skills') `
  -OutputPath (Join-Path $codexHome 'skill-staging\candidate\scan.json')
```

### 3. 生成审核单

```powershell
powershell -ExecutionPolicy Bypass -File .\skill-manager\scripts\render_skill_review_report.ps1 `
  -ScanJsonPath (Join-Path $codexHome 'skill-staging\candidate\scan.json') `
  -OutputPath (Join-Path $codexHome 'skill-staging\candidate\review.md')
```

用户逐项选择：

```text
C1: keep
C2: merge:<existing-skill>
C3: resource-only
C4: archive-only
C5: reject
C6: pending
```

未选择的项目保持 `pending`，不得进入主线。

### 4. 建立共享依赖并回归

```text
CODEX_HOME/tools/
├── bin/                 # 稳定包装器和统一入口
├── runtimes/<name>/     # 独立 Python/Node 运行时
├── config/              # 不含凭据的机器级配置
└── packages/<name>/     # 外部二进制和供应商资源
```

先验证新依赖，再修改 Skill 引用；通过入口、依赖、输出和最小样例测试后，才可以清理旧实现。

## 脚本

- `skill-manager/scripts/inspect_skill_package.ps1`：只读扫描入口、资源、依赖候选和重复项。
- `skill-manager/scripts/render_skill_review_report.ps1`：生成用户审核单。
- `skill-manager/scripts/rearchive_existing_skills.ps1`：安全归档现有主线 Skill，排除 `.obsidian`、凭据和 cookies。
- `skill-manager/references/registry-schema.md`：本地注册表字段约定。
- `skill-manager/evals/evals.json`：行为和触发样例。

## 仓库边界

同步到 GitHub 的内容：

- `skill-manager/`
- 根目录 `README.md`
- 根目录 `.gitignore`

只保存在本地的内容：

- 其他 Skill；
- `CODEX_HOME/skill-registry.yaml`；
- 工具、运行时、外部二进制和机器配置；
- 原始归档包、staging 审核单和测试产物；
- `.env`、token、cookies、插件配置和私人笔记库配置。

## 验证

在提交前运行：

```powershell
git diff --check
powershell -ExecutionPolicy Bypass -File .\skill-manager\scripts\inspect_skill_package.ps1 `
  -PackagePath .\skill-manager `
  -MainlinePath (Join-Path $codexHome 'skills')
```

提交前只暂存允许同步的管理文件；禁止 force push。
