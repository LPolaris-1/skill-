# Skill 拆解审核单

状态：`awaiting-user-selection`

> 这是一份决策单，不是自动安装结果。未勾选的候选项保持待审核，不进入主线。

## 候选项

每个候选项使用下面的结构：

```text
### C1 — <候选名称>
- 来源：<原始包/入口路径>
- 类型：<standards | capabilities | workflows | connectors | template | reference>
- 作用：<用一句话解释它解决什么问题>
- 触发：<自然语言触发场景>
- 依赖：<依赖和配置>
- 重叠：<现有 Skill 或“无”>
- 风险：<凭据、外部副作用、版权、配置同步等>

请选择一个：
- [ ] keep：保留为独立主线 Skill
- [ ] merge:<skill-name>：合并到指定 Skill
- [ ] resource-only：只保留为 references/scripts/assets
- [ ] archive-only：只归档，不进入主线
- [ ] reject：不采用
- [ ] pending：暂不决定
```

## 回复格式

```text
C1: keep
C2: merge:pdf
C3: resource-only
C4: archive-only
```

没有写明的候选项一律按 `pending` 处理。只有用户明确选择后，管理 Skill 才能执行迁移、合并、删除或转正。
