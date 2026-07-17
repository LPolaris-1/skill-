param(
    [Parameter(Mandatory = $true)]
    [string]$ScanJsonPath,
    [Parameter(Mandatory = $true)]
    [string]$OutputPath,
    [string]$SkillName = '',
    [string]$ArchivePath = ''
)

$ErrorActionPreference = 'Stop'
$scan = Get-Content -LiteralPath $ScanJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
if (-not $SkillName) {
    $SkillName = [System.IO.Path]::GetFileName($scan.package_path.TrimEnd('\', '/'))
}

function Get-Class([string]$Name, [string]$Description, [string]$PathValue) {
    $text = "$Name $Description $PathValue"
    if ($Name -match 'skill-manager|skill-creator|brainstorming|grill-me|neat-freak') { return 'standards' }
    if ($Name -match 'agent-reach') { return 'connectors' }
    if ($text -match 'standard|rule|规范|规则|编写|质量') { return 'standards' }
    if ($text -match 'workflow|场景|流程|工作流|任务') { return 'workflows' }
    if ($text -match 'api|connector|连接|外部|平台|search|browser|web') { return 'connectors' }
    return 'capabilities'
}

function Get-Explanation([string]$ClassName) {
    switch ($ClassName) {
        'standards' { return '定义判断标准或工作规则，通常不应承载具体业务执行。' }
        'workflows' { return '面向真实任务的完整流程，负责组织多个步骤或能力。' }
        'connectors' { return '负责连接外部平台、API 或数据源，需重点审查凭据和副作用。' }
        default { return '边界清晰、可重复调用的原子能力，适合被多个工作流复用。' }
    }
}

$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add("# Skill 拆解审核单：$SkillName")
$lines.Add('')
$lines.Add('状态：`awaiting-user-selection`')
$lines.Add('')
$lines.Add("原始包：``$($scan.package_path)``")
if ($ArchivePath) { $lines.Add("归档：``$ArchivePath``") }
$lines.Add('')
$lines.Add('> 请逐项选择。未选择的候选项保持 pending，不进入主线。')
$lines.Add('')
$lines.Add('## 可拆解候选')
$lines.Add('')

$index = 0
foreach ($entry in @($scan.entrypoints)) {
    $index++
    $class = Get-Class $entry.name $entry.description $entry.path
    $lines.Add("### C$index — $($entry.name)")
    $lines.Add("- 来源：``$($entry.path)``")
    $lines.Add("- 类型：``$class``")
    $lines.Add("- 作用：$(Get-Explanation $class)")
    $lines.Add("- 入口描述：$($entry.description)")
    $lines.Add('- 依赖：待人工确认')
    $lines.Add('- 重叠：请结合下方 duplicate_entrypoints 和主线清单判断')
    $lines.Add('- 风险：请检查 sensitive_candidates 和外部连接配置')
    $lines.Add('')
    $lines.Add('请选择一个：')
    $lines.Add('- [ ] keep：保留为独立主线 Skill')
    $lines.Add('- [ ] merge:<skill-name>：合并到指定 Skill')
    $lines.Add('- [ ] resource-only：只保留为 references/scripts/assets')
    $lines.Add('- [ ] archive-only：只归档，不进入主线')
    $lines.Add('- [ ] reject：不采用')
    $lines.Add('- [ ] pending：暂不决定')
    $lines.Add('')
}

if ($index -eq 0) {
    $lines.Add('未发现 SKILL.md 入口；请先确认包结构或声明入口路径。')
    $lines.Add('')
}

$lines.Add('## 资源清单')
$lines.Add('')
foreach ($resource in @($scan.resources)) {
    $lines.Add("- ``$($resource.directory)``：$(@($resource.files).Count) 个文件")
}
if (@($scan.resources).Count -eq 0) { $lines.Add('- 无已识别的标准资源目录。') }
$lines.Add('')

$lines.Add('## 自动发现的风险与重复')
$lines.Add('')
foreach ($item in @($scan.duplicate_entrypoints)) { $lines.Add("- 重复入口：``$($item.path)``，name=``$($item.name)``") }
foreach ($item in @($scan.sensitive_candidates)) { $lines.Add("- 敏感候选文件名：``$($item.path)``；只记录，不复制内容") }
if (@($scan.duplicate_entrypoints).Count -eq 0 -and @($scan.sensitive_candidates).Count -eq 0) { $lines.Add('- 未自动发现重复入口或敏感候选文件名。') }
$lines.Add('')

$lines.Add('## 回复格式')
$lines.Add('')
$lines.Add('```text')
$lines.Add('C1: keep')
$lines.Add('C2: merge:已有skill名')
$lines.Add('C3: resource-only')
$lines.Add('```')
$lines.Add('')
$lines.Add('没有写明的候选项一律按 `pending` 处理。')

$parent = Split-Path -Parent $OutputPath
if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
[System.IO.File]::WriteAllText([System.IO.Path]::GetFullPath($OutputPath), ($lines -join "`n"), [System.Text.UTF8Encoding]::new($false))
Get-Content -LiteralPath $OutputPath -Raw -Encoding UTF8
