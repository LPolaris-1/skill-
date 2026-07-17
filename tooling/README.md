# Codex 统一工具目录

实际运行目录：`C:\Users\HUAWEI\.codex\tools\`

## 目录约定

- `bin/`：稳定命令入口，加入用户 PATH
- `office/`：共享 Office/LibreOffice 转换器
- `node/`：OpenCLI、mcporter 的 npm 前缀目录
- `runtimes/agent-reach/`：agent-reach 独立 Python 运行时
- `gh/`、`ffmpeg/`：固定版本的桌面工具

## 入口

- `agent-reach`
- `opencli`
- `mcporter`
- `yt-dlp`
- `gh`
- `ffmpeg`
- `soffice-convert`

Skill 只引用这些入口，不再直接引用某个 Skill 目录中的私有脚本。
