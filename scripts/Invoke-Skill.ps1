<#
.SYNOPSIS
PowerShell runner for standalone skill repository aut-pdf-merge-split-watermark-batch.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/aut-pdf-merge-split-watermark-batch'
)

$ErrorActionPreference = 'Stop'
$SkillId = '234'
$SkillSlug = 'aut-pdf-merge-split-watermark-batch'
$RepoUrl = 'https://github.com/vbc-official/aut-pdf-merge-split-watermark-batch.git'

$RequiredInputs = @(
    @{ Field = 'Source PDFs & Ordering Rule'; Detail = 'Input directory or manifest CSV, sort order (natural filename, date, or explicit list), and password handling if encrypted.' },
    @{ Field = 'Operation Type'; Detail = 'Merge, split (ranges/chunks), compress (target DPI/size), watermark (text/opacity/angle), or metadata scrub.' },
    @{ Field = 'Preferred Toolchain'; Detail = 'CLI tools (`qpdf`, `pdftk`, `gs`/Ghostscript) or Python (`pypdf`, `pymupdf`/`fitz`, `reportlab`).' },
    @{ Field = 'Quality & Compliance Constraints'; Detail = 'Target max file size, minimum image DPI (e.g., 150 DPI for screen, 300 DPI for print), and PDF/A or encryption needs.' }
)
$Checklist = @(
    'Batch script supporting `--dry-run`, natural sorting, and separate output directory.',
    'Integrity check (`qpdf --check`) and page-count invariant assertion per output PDF.',
    'Non-destructive watermark/compression settings preserving selectable vector text.',
    'Summary report logging input/output sizes, page counts, and any skipped/encrypted files.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Batch Merging, Splitting, Compressing, and Watermarking PDFs'
            Category = 'Workflow Automation & Scripting'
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
