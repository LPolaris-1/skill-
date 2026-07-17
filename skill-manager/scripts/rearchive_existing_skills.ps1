param(
    [string]$MainlinePath = 'C:\Users\HUAWEI\.codex\skills',
    [string]$ProjectSkillsPath = '',
    [string]$ArchiveRoot = 'C:\Users\HUAWEI\.codex\skill-archive\existing-skills',
    [string]$OutputPath = '',
    [string]$DateTag = (Get-Date -Format 'yyyy-MM-dd'),
    [string[]]$OnlyNames = @(),
    [switch]$IncludeSystem
)

$ErrorActionPreference = 'Stop'

if (-not $ProjectSkillsPath) {
    $ProjectSkillsPath = @(Get-ChildItem -LiteralPath 'C:\Users\HUAWEI\Vault' -Directory -Force |
        ForEach-Object { Join-Path $_.FullName '.agents\skills' } |
        Where-Object { Test-Path -LiteralPath $_ -PathType Container } | Select-Object -First 1)[0]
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

function Archive-SkillRoot([string]$SourceRoot, [string]$Scope, [string[]]$SkipNames) {
    if (-not (Test-Path -LiteralPath $SourceRoot -PathType Container)) { return @() }
    $items = @(Get-ChildItem -LiteralPath $SourceRoot -Directory -Force | Where-Object {
        $_.Name -notin $SkipNames -and $_.LinkType -ne 'Junction' -and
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
