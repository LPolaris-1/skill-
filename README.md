# skill-manager

Codex Skill 的归档、拆解、去重和主线入库管理器。

## 设计原则

原始下载包永远先进入归档区；只有经过只读扫描、角色拆解和重复能力判断的内容，才可以形成主线入口。原始包、处理中间态、Obsidian 配置和凭据不进入主线仓库或云同步范围。

## 目录

- `skill-manager/SKILL.md`：运行规则
- `skill-manager/scripts/inspect_skill_package.ps1`：只读扫描器
- `skill-manager/references/registry-schema.md`：注册表字段
- `skill-manager/evals/evals.json`：触发与行为测试样例
- `docs/`：设计记录

## 验证

```powershell
powershell -ExecutionPolicy Bypass -File .\skill-manager\scripts\inspect_skill_package.ps1 -PackagePath .\skill-manager
```
