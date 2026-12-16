$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$facadePath = Join-Path $root '.opencode/skills/cinema/SKILL.md'
$specPath = Join-Path $root '.scratch/cinema-skills/spec.md'
$issuesPath = Join-Path $root '.scratch/cinema-skills/issues'

$failures = [System.Collections.Generic.List[string]]::new()

function Assert-Check {
    param([string]$Name, [bool]$Ok)
    if ($Ok) {
        Write-Host ("OK   {0}" -f $Name)
    } else {
        Write-Host ("FAIL {0}" -f $Name)
        $script:failures.Add($Name)
    }
}

Assert-Check 'Facade SKILL.md exists' (Test-Path $facadePath)
Assert-Check 'Spec exists' (Test-Path $specPath)
Assert-Check 'Issues directory exists' (Test-Path $issuesPath)

if (-not ((Test-Path $facadePath) -and (Test-Path $specPath))) {
    exit 1
}

$facade = Get-Content -Raw -Encoding UTF8 $facadePath
$spec = Get-Content -Raw -Encoding UTF8 $specPath
$docs = @($facade, $spec)
Get-ChildItem -File -Filter '*.md' $issuesPath | ForEach-Object { $docs += Get-Content -Raw -Encoding UTF8 $_.FullName }

Assert-Check 'Facade frontmatter' ($facade.Contains('name: cinema') -and $facade.Contains('disable-model-invocation: true'))

$modes = @('setup', 'sources', 'preferences', 'scan', 'review', 'status')
Assert-Check 'All six modes' ((@($modes | Where-Object { -not $facade.Contains('`' + $_ + '`') })).Count -eq 0)

$steps = @('cinema-crawl', 'cinema-imdb', 'cinema-triage', 'cinema-rank', 'cinema-report')
$indices = @($steps | ForEach-Object { $facade.IndexOf('`' + $_ + '`') })
Assert-Check 'Pipeline steps present' ((@($indices | Where-Object { $_ -lt 0 })).Count -eq 0)
Assert-Check 'Pipeline order' (($indices -join ',') -eq (($indices | Sort-Object) -join ','))

$names = @($docs | ForEach-Object { [regex]::Matches($_, 'cinema-[a-z-]+') } | ForEach-Object { $_.Value } | Sort-Object -Unique)
Assert-Check 'Internal names are two words' ((@($names | Where-Object { $_ -notmatch '^cinema-[a-z]+$' })).Count -eq 0)

$stale = @('cinema-crawl-source', 'cinema-imdb-lookup', 'cinema-release-triage', 'cinema-match-and-rank')
Assert-Check 'No stale internal names' ((@($docs | Where-Object { $text = $_; @($stale | Where-Object { $text.Contains($_) }).Count -gt 0 })).Count -eq 0)

$specNames = @([regex]::Matches($spec, 'cinema-[a-z-]+') | ForEach-Object { $_.Value } | Sort-Object -Unique)
Assert-Check 'Facade and spec agree on internal names' (($names -join ',') -eq ($specNames -join ','))

Assert-Check 'Facade avoids glossary synonyms' ((-not $facade.Contains('фильтр')) -and (-not $facade.Contains('отзыв')))

if ($failures.Count -gt 0) {
    Write-Host ("{0} check(s) failed." -f $failures.Count)
    exit 1
}
Write-Host 'All skill checks passed.'
