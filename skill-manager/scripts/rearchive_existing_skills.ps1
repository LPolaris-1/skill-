param(
    [string]$MainlinePath = '',
    [string]$ProjectSkillsPath = '',
    [string]$ArchiveRoot = '',
    [string]$OutputPath = '',
    [string]$DateTag = (Get-Date -Format 'yyyy-MM-dd'),
    [string[]]$OnlyNames = @(),
    [switch]$IncludeSystem
)

$ErrorActionPreference = 'Stop'

function Get-CodexHome {
    if ($env:CODEX_HOME) { return [System.IO.Path]::GetFullPath($env:CODEX_HOME) }
    return Join-Path ([Environment]::GetFolderPath('UserProfile')) '.codex'
}

$codexHome = Get-CodexHome
if (-not $MainlinePath) { $MainlinePath = Join-Path $codexHome 'skills' }
if (-not $ArchiveRoot) {
    $ArchiveRoot = Join-Path (Join-Path $codexHome 'skill-archive') 'existing-skills'
}

if (-not $ProjectSkillsPath) {
    $vaultRoot = if ($env:OBSIDIAN_VAULT) {
        [System.IO.Path]::GetFullPath($env:OBSIDIAN_VAULT)
    } else {
        Join-Path ([Environment]::GetFolderPath('UserProfile')) 'Vault'
    }
    if (Test-Path -LiteralPath $vaultRoot -PathType Container) {
        $ProjectSkillsPath = @(Get-ChildItem -LiteralPath $vaultRoot -Directory -Force |
            ForEach-Object { Join-Path (Join-Path $_.FullName '.agents') 'skills' } |
            Where-Object { Test-Path -LiteralPath $_ -PathType Container } | Select-Object -First 1)[0]
    }
}

function Test-SensitiveRelativePath([string]$RelativePath) {
    return $RelativePath -match '(^|[\\/])\.obsidian([\\/]|$)' -or
        $RelativePath -match '(^|[\\/])\.env($|\.(local|production|development|secret))' -or
        $RelativePath -match '(^|[\\/])(credentials?|cookies?)(\.(json|txt|csv|yaml|yml|toml|ini|db))?$'
}

function Get-SkillHeader([string]$PathValue, [string]$RootPath) {
    $lines = Get-Content -LiteralPath $PathValue -Encoding UTF8 -TotalCount 50
    $name = ''
    $description = ''
    foreach ($line in $lines) {
        if (-not $name -and $line -match '^\s*name:\s*(.+?)\s*$') { $name = $Matches[1].Trim('"', "'") }
        if (-not $description -and $line -match '^\s*description:\s*(.+?)\s*$') { $description = $Matches[1].Trim('"', "'") }
    }
    [ordered]@{
        path = $PathValue.Substring($RootPath.Length).TrimStart('\', '/')
        name = $name
        description = $description
    }
}

function Get-ContentHash($Files, [string]$RootPath) {
    $lines = foreach ($file in ($Files | Sort-Object FullName)) {
        $relative = $file.FullName.Substring($RootPath.Length).TrimStart('\', '/')
        "$relative`t$((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash)"
    }
    $bytes = [System.Text.Encoding]::UTF8.GetBytes(($lines -join "`n"))
    $hash = [System.Security.Cryptography.SHA256]::Create().ComputeHash($bytes)
    ([System.BitConverter]::ToString($hash) -replace '-', '').ToLowerInvariant()
}

function Test-LinkItem($Item) {
    return $Item.LinkType -in @('Junction', 'SymbolicLink') -or
        (($Item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)
}

function Archive-SkillRoot([string]$SourceRoot, [string]$Scope, [string[]]$SkipNames) {
    if (-not (Test-Path -LiteralPath $SourceRoot -PathType Container)) { return @() }
    $items = @(Get-ChildItem -LiteralPath $SourceRoot -Directory -Force | Where-Object {
        $_.Name -notin $SkipNames -and -not (Test-LinkItem $_) -and
        (($OnlyNames.Count -eq 0) -or ($_.Name -in $OnlyNames))
    })
    $results = @()
    foreach ($item in $items) {
        $destination = Join-Path (Join-Path $ArchiveRoot $Scope) (Join-Path $DateTag $item.Name)
        if (Test-Path -LiteralPath $destination) { throw "Archive destination already exists; refusing to overwrite: $destination" }
        $files = @(Get-ChildItem -LiteralPath $item.FullName -File -Recurse -Force)
        $excluded = @($files | Where-Object {
            $_.FullName.Substring($item.FullName.Length).TrimStart('\', '/') | ForEach-Object { Test-SensitiveRelativePath $_ }
        })
        $included = @($files | Where-Object { $_.FullName -notin @($excluded.FullName) })
        $entrypoints = @(Get-ChildItem -LiteralPath $item.FullName -Filter 'SKILL.md' -File -Recurse | ForEach-Object {
            Get-SkillHeader $_.FullName $item.FullName
        })

        New-Item -ItemType Directory -Force -Path $destination | Out-Null
        foreach ($file in $included) {
            $relative = $file.FullName.Substring($item.FullName.Length).TrimStart('\', '/')
            $target = Join-Path $destination $relative
            $parent = Split-Path -Parent $target
            if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
            Copy-Item -LiteralPath $file.FullName -Destination $target -Force
        }
        $metadata = [ordered]@{
            source = $item.FullName
            scope = $Scope
            archived_at = (Get-Date).ToString('o')
            original_file_count = $files.Count
            archived_file_count = $included.Count
            excluded_sensitive_files = @($excluded | ForEach-Object { $_.FullName.Substring($item.FullName.Length).TrimStart('\', '/') })
            content_hash = Get-ContentHash $included $item.FullName
            entrypoints = $entrypoints
        }
        $metadata | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $destination 'ARCHIVE-METADATA.json') -Encoding UTF8
        $results += [ordered]@{
            name = $item.Name
            source = $item.FullName
            archive = $destination
            scope = $Scope
            original_file_count = $files.Count
            archived_file_count = $included.Count
            excluded_sensitive_files = @($metadata.excluded_sensitive_files)
            content_hash = $metadata.content_hash
            entrypoints = $entrypoints
            top_level_directories = @(Get-ChildItem -LiteralPath $item.FullName -Directory -Force | ForEach-Object { $_.Name })
        }
    }
    return $results
}

$skipMainline = if ($IncludeSystem) { @() } else { @('.system') }
$mainlineResults = @(Archive-SkillRoot $MainlinePath 'mainline' $skipMainline)
$projectResults = @(Archive-SkillRoot $ProjectSkillsPath 'vault-project-only' @())
$result = [ordered]@{
    archive_root = $ArchiveRoot
    date_tag = $DateTag
    system_directory_skipped = (-not $IncludeSystem)
    source_roots = @($MainlinePath, $ProjectSkillsPath)
    only_names = $OnlyNames
    exclusions = @('.obsidian', '.env.local/.env.production/.env.development/.env.secret', 'credentials/cookies JSON/TXT/CSV/YAML/TOML/INI/DB files')
    mainline = $mainlineResults
    vault_project_only = $projectResults
}

$json = $result | ConvertTo-Json -Depth 10
if ($OutputPath) {
    $parent = Split-Path -Parent $OutputPath
    if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    [System.IO.File]::WriteAllText([System.IO.Path]::GetFullPath($OutputPath), $json, [System.Text.UTF8Encoding]::new($false))
}
$json
