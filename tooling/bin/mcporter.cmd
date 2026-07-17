@echo off
set "MCPORTER_CONFIG=%~dp0..\config\mcporter.json"
"%~dp0..\node\mcporter.cmd" %*
