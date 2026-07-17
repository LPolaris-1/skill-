# Agent Reach 本地维护层

上游源码来自 `https://github.com/Panniantong/agent-reach`，实际运行副本位于：

```text
C:\Users\HUAWEI\.codex\tools\agent-reach\source
```

本地只保留一个兼容补丁：`patches/probe.py.patch`。它让 Agent Reach 在 Codex 受限启动环境中自动发现统一工具目录，并通过 `MCPORTER_CONFIG` 使用：

```text
C:\Users\HUAWEI\.codex\tools\config\mcporter.json
```

重新安装上游版本后，需要重新应用该补丁，再运行：

```powershell
C:\Users\HUAWEI\.codex\tools\bin\tool-doctor.cmd -Json
```
