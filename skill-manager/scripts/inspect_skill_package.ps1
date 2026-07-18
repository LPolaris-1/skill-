param(
    [Parameter(Mandatory = $true)]
    [string]$PackagePath,
    [string]$MainlinePath = '',
    [string]$OutputPath = ''
)

$ErrorActionPreference = 'Stop'

function Get-CodexHome {
    if ($env:CODEX_HOME) { return [System.IO.Path]::GetFullPath($env:CODEX_HOME) }
    return Join-Path ([Environment]::GetFolderPath('UserProfile')) '.codex'
}

function Resolve-ExistingPath([string]$PathValue) {
    $resolved = Resolve-Path -LiteralPath $PathValue -ErrorAction Stop
    return $resolved.Path
}

function Read-SkillHeader([string]$PathValue) {
    $lines = Get-Content -LiteralPath $PathValue -Encoding UTF8 -TotalCount 50
    $name = ''
    $description = ''
    foreach ($line in $lines) {
        if (-not $name -and $line -match '^\s*name:\s*(.+?)\s*$') { $name = $Matches[1].Trim('"', "'") }
        if (-not $description -and $line -match '^\s*description:\s*(.+?)\s*$') { $description = $Matches[1].Trim('"', "'") }
    }
    return [ordered]@{ path = $PathValue; name = $name; description = $description }
}

$package = Resolve-ExistingPath $PackagePath
$codexHome = Get-CodexHome
if (-not $MainlinePath) { $MainlinePath = Join-Path $codexHome 'skills' }
$mainline = $null
if (Test-Path -LiteralPath $MainlinePath) { $mainline = Resolve-ExistingPath $MainlinePath }

$allFiles = @(Get-ChildItem -LiteralPath $package -File -Recurse | ForEach-Object {
    [ordered]@{
        path = $_.FullName.Substring($package.Length).TrimStart('\', '/')
        extension = $_.Extension
        length = $_.Length
    }
})

$entrypoints = @(Get-ChildItem -LiteralPath $package -Filter 'SKILL.md' -File -Recurse | ForEach-Object {
    Read-SkillHeader $_.FullName
})

$resourceDirs = @('scripts', 'references', 'assets', 'templates', 'examples', 'modes')
$resources = @($resourceDirs | ForEach-Object {
    $candidate = Join-Path $package $_
    if (Test-Path -LiteralPath $candidate -PathType Container) {
        [ordered]@{ directory = $_; files = @(Get-ChildItem -LiteralPath $candidate -File -Recurse | ForEach-Object { $_.FullName.Substring($package.Length).TrimStart('\', '/') }) }
    }
})

$sensitiveCandidates = @($allFiles | Where-Object {
    $_.path -match '(^|[\\/])\.env($|\.)' -or
    $_.path -match '(^|[\\/])credentials?([._-]|$)' -or
    $_.path -match '(^|[\\/])config([._-]|$)'
})

$mainlineEntries = @()
if ($mainline) {
    $mainlineEntries = @(Get-ChildItem -LiteralPath $mainline -Directory | ForEach-Object {
        $skillFile = Join-Path $_.FullName 'SKILL.md'
        if (Test-Path -LiteralPath $skillFile -PathType Leaf) {
            Read-SkillHeader $skillFile
        } else {
            [ordered]@{ path = $_.FullName; name = $_.Name; description = ''; missing_entrypoint = $true }
        }
    })
}

$packageNames = @($entrypoints | Where-Object { $_.name } | ForEach-Object { $_.name })
$duplicates = @($mainlineEntries | Where-Object { $_.name -and $_.name -in $packageNames })

$result = [ordered]@{
    read_only = $true
    package_path = $package
    mainline_path = $mainline
    files = $allFiles
    entrypoints = $entrypoints
    resources = $resources
    sensitive_candidates = $sensitiveCandidates
    mainline_entries = $mainlineEntries
    duplicate_entrypoints = $duplicates
}

$json = $result | ConvertTo-Json -Depth 8
if ($OutputPath) {
    $parent = Split-Path -Parent $OutputPath
    if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    [System.IO.File]::WriteAllText([System.IO.Path]::GetFullPath($OutputPath), $json, [System.Text.UTF8Encoding]::new($false))
}
$json
