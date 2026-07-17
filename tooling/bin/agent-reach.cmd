@echo off
set "CODEX_TOOLS=%~dp0.."
set "PATH=%CODEX_TOOLS%\runtimes\agent-reach\Scripts;%CODEX_TOOLS%\node;%CODEX_TOOLS%\gh\package\bin;%CODEX_TOOLS%\ffmpeg\package\ffmpeg-master-latest-win64-gpl\bin;%PATH%"
set "MCPORTER_CONFIG=%CODEX_TOOLS%\config\mcporter.json"
"%CODEX_TOOLS%\runtimes\agent-reach\Scripts\agent-reach.exe" %*
