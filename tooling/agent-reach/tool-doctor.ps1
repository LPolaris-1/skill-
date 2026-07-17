param(
    [switch]$Json
)

$tools = Split-Path -Parent $PSScriptRoot
$bin = Join-Path $tools 'bin'
$runtime = Join-Path $tools 'runtimes\agent-reach\Scripts\python.exe'
$source = Join-Path $tools 'agent-reach\source'
$env:MCPORTER_CONFIG = Join-Path $tools 'config\mcporter.json'
$env:PATH = (@(
    (Join-Path $tools 'bin'),
    (Join-Path $tools 'runtimes\agent-reach\Scripts'),
    (Join-Path $tools 'node'),
    (Join-Path $tools 'gh\package\bin'),
    (Join-Path $tools 'ffmpeg\package\ffmpeg-master-latest-win64-gpl\bin'),
    $env:PATH
) -join ';')

$commands = @('agent-reach', 'opencli', 'mcporter', 'yt-dlp', 'gh', 'ffmpeg', 'soffice-convert')
$result = [ordered]@{
    tools_root = $tools
    runtime = $runtime
    source = $source
    commands = [ordered]@{}
}

foreach ($name in $commands) {
    $cmd = Get-Command $name -ErrorAction SilentlyContinue
    $result.commands[$name] = [ordered]@{
        available = [bool]$cmd
        source = if ($cmd) { $cmd.Source } else { $null }
    }
}

if (Test-Path -LiteralPath $runtime) {
    $doctorArgs = @('-m', 'agent_reach.cli', 'doctor')
    if ($Json) { $doctorArgs += '--json' }
    $env:PYTHONPATH = $source
    & $runtime @doctorArgs
    exit $LASTEXITCODE
}

if ($Json) {
    $result | ConvertTo-Json -Depth 5
} else {
    $result | Format-List
}
exit 1
