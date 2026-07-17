# skill-manager

Codex Skill 的归档、拆解、去重和主线入库管理器。

本仓库只同步 `skill-manager` 本身。其他 Skill、工具链和本机注册状态只在本地保存。

## 设计原则

原始下载包永远先进入归档区；只有经过只读扫描、角色拆解和重复能力判断的内容，才可以形成主线入口。原始包、处理中间态、Obsidian 配置和凭据不进入主线仓库或云同步范围。

## 目录

- `skill-manager/SKILL.md`：运行规则
- `skill-manager/scripts/inspect_skill_package.ps1`：只读扫描器
- `skill-manager/references/registry-schema.md`：注册表字段
- `skill-manager/evals/evals.json`：触发与行为测试样例
- `C:\Users\HUAWEI\.codex\skill-registry.yaml`：本机主线 Skill 注册表（不进 Git）

## Git 同步边界

- 同步：`skill-manager/`、根目录 `README.md`、`.gitignore`
- 本地：`registry/`、`tooling/`、其他 Skill、运行时、归档、staging 和 Obsidian 配置
- 管理 Skill 每次验证通过的改动自动提交并 push 到 `origin`
- 其他 Skill 的改动不得进入本仓库

## 验证

```powershell
powershell -ExecutionPolicy Bypass -File .\skill-manager\scripts\inspect_skill_package.ps1 -PackagePath .\skill-manager
```
