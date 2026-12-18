<#
.SYNOPSIS
PowerShell runner for standalone skill repository sql-mongodb-document-aggregation.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/sql-mongodb-document-aggregation'
)

$ErrorActionPreference = 'Stop'
$SkillId = '064'
$SkillSlug = 'sql-mongodb-document-aggregation'
$RepoUrl = 'https://github.com/vbc-official/sql-mongodb-document-aggregation.git'

$RequiredInputs = @(
    @{ Field = 'Document Shapes & Growth'; Detail = 'Sample BSON documents, nested array cardinalities, and update patterns.' },
    @{ Field = 'Top Queries & Pipelines'; Detail = 'Find queries and aggregation pipelines with sort/filter requirements.' },
    @{ Field = 'MongoDB Version & Topology'; Detail = 'MongoDB 6.0/7.0/8.0, replica set or sharded cluster, and RAM size.' },
    @{ Field = 'Consistency Needs'; Detail = 'Read/write concern requirements and multi-document transaction usage.' }
)
$Checklist = @(
    'Refactored BSON document schema with $jsonSchema validator.',
    'ESR-ordered compound and partial index definitions.',
    'Optimized aggregation pipeline with early $match/$sort.',
    'explain(''executionStats'') report showing IXSCAN and bounded docsExamined.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'MongoDB Document Modeling and Aggregation Pipeline Optimization'
            Category = 'Database & SQL Engineering'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
