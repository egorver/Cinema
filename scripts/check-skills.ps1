$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$facadePath = Join-Path $root '.opencode/skills/cinema/SKILL.md'
$specPath = Join-Path $root '.scratch/cinema-skills/spec.md'
$issuesPath = Join-Path $root '.scratch/cinema-skills/issues'
$crawlSkillPath = Join-Path $root '.opencode/skills/cinema-crawl/SKILL.md'
$manageSkillPath = Join-Path $root '.opencode/skills/cinema-manage/SKILL.md'
$preferencesSkillPath = Join-Path $root '.opencode/skills/cinema-preferences/SKILL.md'
$sourcesExamplePath = Join-Path $root 'config/sources.example.yaml'
$preferencesExamplePath = Join-Path $root 'config/preferences.example.yaml'
$adaptersPath = Join-Path $root 'adapters'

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

function Assert-InternalSkill {
    param([string]$Name, [string]$Path, [string]$SkillName)
    $text = if (Test-Path $Path) { Get-Content -Raw -Encoding UTF8 $Path } else { '' }
    Assert-Check $Name (
        (Test-Path $Path) -and
        [regex]::IsMatch($text, '(?m)^name:\s*' + $SkillName + '\s*$') -and
        [regex]::IsMatch($text, '(?m)^description:\s*\S+') -and
        -not [regex]::IsMatch($text, '(?m)^disable-model-invocation:\s*true')
    )
}

function Assert-ContainsAll {
    param([string]$Name, [string]$Text, [string[]]$Tokens)
    $missing = @($Tokens | Where-Object { -not $Text.Contains($_) })
    Assert-Check $Name ($missing.Count -eq 0)
}

function Assert-OrderedContains {
    param([string]$Name, [string]$Text, [string[]]$Tokens)
    $positions = @()
    foreach ($token in $Tokens) {
        $position = $Text.IndexOf('`' + $token + '`')
        if ($position -lt 0) { $position = $Text.IndexOf('- ' + $token) }
        $positions += $position
    }
    Assert-Check $Name (
        (@($positions | Where-Object { $_ -lt 0 }).Count -eq 0) -and
        (($positions -join ',') -eq (($positions | Sort-Object) -join ','))
    )
}

Assert-Check 'Facade SKILL.md exists' (Test-Path $facadePath)
Assert-Check 'Spec exists' (Test-Path $specPath)
Assert-Check 'Issues directory exists' (Test-Path $issuesPath)

Assert-InternalSkill 'Internal cinema-crawl skill is present and model-invoked' $crawlSkillPath 'cinema-crawl'
Assert-InternalSkill 'Internal cinema-manage skill is present and model-invoked' $manageSkillPath 'cinema-manage'
Assert-InternalSkill 'Internal cinema-preferences skill is present and model-invoked' $preferencesSkillPath 'cinema-preferences'

$sourcesExample = if (Test-Path $sourcesExamplePath) { Get-Content -Raw -Encoding UTF8 $sourcesExamplePath } else { '' }
$sourceKeys = @('sources:', 'id:', 'url:', 'sections:', 'maxPages:', 'maxNesting:')
Assert-ContainsAll 'Sources template declares sections with maxPages/maxNesting' $sourcesExample $sourceKeys
Assert-Check 'Sources template has no interesting flag' (-not $sourcesExample.Contains('interesting'))

$preferencesExample = if (Test-Path $preferencesExamplePath) { Get-Content -Raw -Encoding UTF8 $preferencesExamplePath } else { '' }
$qualitySet = @(
    'CAM/TS', 'VHSRip', 'TC/SCR/R5', 'DVDRip', 'DVD',
    'WEB/BD/WEB-DL/HDTV rip 720p', 'WEB/BD/WEB-DL/HDTV rip 1080p', 'WEB/BD/WEB-DL/HDTV rip 2160p',
    'BD Remux 1080p', 'BD Remux 2160p', 'Blu-ray 1080p', 'Blu-ray 2160p'
)
$qualityDefaults = @(
    'WEB/BD/WEB-DL/HDTV rip 720p', 'WEB/BD/WEB-DL/HDTV rip 1080p', 'WEB/BD/WEB-DL/HDTV rip 2160p'
)
$preferenceKeys = @('genres:', 'like:', 'dislike:', 'highlightRating:', 'minYear:', 'awards:', 'persons:', 'directors:', 'actors:', 'others:', 'weights:', 'rating:', 'genre:', 'person:', 'award:', 'allowedQualities:')
Assert-ContainsAll 'Preferences template declares all profile fields' $preferencesExample $preferenceKeys
Assert-OrderedContains 'Preferences template selects the three rip qualities in order' $preferencesExample $qualityDefaults
Assert-Check 'Preferences template drops the quality threshold' (-not $preferencesExample.Contains('minQuality'))
Assert-Check 'Preferences template groups persons by role' (
    $preferencesExample.Contains('directors:') -and
    $preferencesExample.Contains('actors:') -and
    $preferencesExample.Contains('others:')
)
Assert-Check 'Preferences template keeps all weights together' (
    $preferencesExample.Contains('weights:') -and
    (-not $preferencesExample.Contains('ratingWeight'))
)

$adapters = @(if (Test-Path $adaptersPath) { Get-ChildItem -File -Filter '*.md' $adaptersPath } else { @() })
$adapterKeys = @('name', 'url', 'page', 'resolutionTokens')
$incompleteAdapters = @($adapters | Where-Object {
    $text = Get-Content -Raw -Encoding UTF8 $_.FullName
    (@($adapterKeys | Where-Object { -not $text.Contains($_) }).Count -gt 0)
})
Assert-Check 'Adapters document release extraction' (($adapters.Count -gt 0) -and ($incompleteAdapters.Count -eq 0))

if (-not ((Test-Path $facadePath) -and (Test-Path $specPath))) {
    exit 1
}

$facade = Get-Content -Raw -Encoding UTF8 $facadePath
$spec = Get-Content -Raw -Encoding UTF8 $specPath
$manage = if (Test-Path $manageSkillPath) { Get-Content -Raw -Encoding UTF8 $manageSkillPath } else { '' }
$preferencesSkill = if (Test-Path $preferencesSkillPath) { Get-Content -Raw -Encoding UTF8 $preferencesSkillPath } else { '' }
$docs = @($facade, $spec)
Get-ChildItem -File -Filter '*.md' $issuesPath | ForEach-Object { $docs += Get-Content -Raw -Encoding UTF8 $_.FullName }

Assert-Check 'Facade frontmatter' ($facade.Contains('name: cinema') -and $facade.Contains('disable-model-invocation: true'))

$facadeSources = [regex]::Match($facade, '(?ms)^## `sources`[ \t]*\r?\n(.*?)(?=^## )').Groups[1].Value
Assert-Check 'Facade sources mode calls cinema-manage' (
    $facadeSources.Contains('`cinema-manage`') -and (-not $facadeSources.Contains('`cinema-crawl`'))
)

$facadePreferences = [regex]::Match($facade, '(?ms)^## `preferences`[ \t]*\r?\n(.*?)(?=^## )').Groups[1].Value
Assert-Check 'Facade preferences mode calls cinema-preferences' (
    $facadePreferences.Contains('`cinema-preferences`') -and (-not $facadePreferences.Contains('`cinema-crawl`'))
)
Assert-Check 'Facade preferences mode explains highlightRating as non-rejecting' (
    $facadePreferences.Contains('порог рекомендуемости') -and
    $facadePreferences.Contains('не штрафуется') -and
    $facadePreferences.Contains('не исключает')
)
Assert-Check 'Facade preferences mode does not require config keys' (
    $facadePreferences.Contains('не как то, что пользователь обязан ввести')
)
Assert-ContainsAll 'Preferences skill shows a grouped menu' $preferencesSkill @('Жанры', 'Персоны', 'Награды', 'Веса', 'Пороги')
Assert-ContainsAll 'Preferences skill classifies persons by role' $preferencesSkill @('режиссёры', 'актёры', 'другие участники')
Assert-Check 'Preferences skill uses checkboxes with plain-language state' (
    $preferencesSkill.Contains('чекбоксом') -and
    $preferencesSkill.Contains('Подпись должна рассказывать, что внутри может быть')
)
Assert-Check 'Preferences skill hides config keys and spells out IMDb rating' (
    $preferencesSkill.Contains('Ключи конфига в диалоге не показывай') -and
    $preferencesSkill.Contains('рейтинг IMDb') -and
    $facadePreferences.Contains('рейтинг IMDb')
)
Assert-Check 'Preferences menu selects one item at a time' (
    $preferencesSkill.Contains('Выбор всегда один') -and
    $facadePreferences.Contains('ровно одну группу')
)
Assert-Check 'Persons submenu combines role and polarity' (
    $preferencesSkill.Contains('любимые режиссёры') -and
    $preferencesSkill.Contains('нелюбимые актёры') -and
    $facadePreferences.Contains('нелюбимые режиссёры')
)
Assert-Check 'Preferences wording names contents and finish keeps user values' (
    $preferencesSkill.Contains('не заданы') -and
    $preferencesSkill.Contains('Не пиши в диалогах «уже добавлено» и «по умолчанию»') -and
    $facadePreferences.Contains('включая заданные пользователем')
)
Assert-Check 'Preferences descriptions have no prefixes' (
    $preferencesSkill.Contains('Не добавляй «сейчас»') -and
    $facadePreferences.Contains('не добавляй «сейчас»')
)
Assert-Check 'Preferences steps back to the right menu' (
    $preferencesSkill.Contains('в группе с одним полем — к меню групп') -and
    $preferencesSkill.Contains('в группе с несколькими — к меню полей') -and
    $facadePreferences.Contains('в группе с одним полем — к меню групп') -and
    $preferencesSkill.Contains('«Вернуться к группам»') -and
    $facadePreferences.Contains('«Вернуться к жанрам»')
)
Assert-Check 'Preferences stays in value dialog after edits' (
    $preferencesSkill.Contains('оставайся в диалоге значения') -and
    $facadePreferences.Contains('оставайся в диалоге значения')
)
Assert-Check 'Preferences scalar edits step back' (
    $preferencesSkill.Contains('После нового значения или сброса') -and
    $facadePreferences.Contains('после нового значения или сброса')
)
$preferencesFlow = [regex]::Match($preferencesSkill, '(?ms)^## Порядок диалогов[ \t]*\r?\n(.*?)(?=^## )').Groups[1].Value
Assert-Check 'Preferences defines dialog order' (
    $preferencesFlow.Contains('Меню групп') -and
    $preferencesFlow.Contains('меню полей пропускай') -and
    $preferencesFlow.Contains('Завершение только из меню групп')
)
Assert-Check 'Facade skips field menu for single-field group' (
    $facadePreferences.Contains('В группе с одним полем меню полей пропускай')
)
Assert-Check 'Preferences list dialog has add, remove and return; reset only for scalars' (
    $preferencesSkill.Contains('четыре варианта') -and
    $preferencesSkill.Contains('«Добавить …»') -and
    $preferencesSkill.Contains('«Убрать …»') -and
    $preferencesSkill.Contains('только для одиночных полей') -and
    $facadePreferences.Contains('четыре варианта') -and
    $facadePreferences.Contains('только для одиночных полей')
)
Assert-Check 'Preferences quality field uses an ordered list dialog' (
    $preferencesSkill.Contains('| Пороги | Допустимые качества | `allowedQualities` |') -and
    $preferencesSkill.Contains('плоский список') -and
    $preferencesSkill.Contains('чекбокс') -and
    $preferencesSkill.Contains('«Добавить …»') -and
    $preferencesSkill.Contains('«Убрать …»') -and
    $facadePreferences.Contains('плоский список')
)
Assert-Check 'Reset stays only on scalar fields' (
    $preferencesSkill.Contains('— рейтинг IMDb, минимальный год, веса') -and
    (-not $preferencesSkill.Contains('порог качества')) -and
    (-not $facadePreferences.Contains('порог качества'))
)
Assert-Check 'Preferences scalar dialog drops duplicate keep option' (
    $preferencesSkill.Contains('Пункта «оставить без изменений» в диалоге нет') -and
    $facadePreferences.Contains('не добавляй «оставить без изменений»')
)
Assert-Check 'Preferences confirms once on finish' (
    $preferencesSkill.Contains('Не проси подтверждения после каждого поля') -and
    $facadePreferences.Contains('подтверждение запрашивается один раз при завершении')
)
Assert-Check 'Preferences dialog does not explain single selection' (
    $preferencesSkill.Contains('Не объясняй пользователю, что выбор один') -and
    $facadePreferences.Contains('Не объясняй пользователю, что выбор один')
)
$preferencesGroups = [regex]::Match($preferencesSkill, '(?ms)^## Группы настроек[ \t]*\r?\n(.*?)(?=^## )').Groups[1].Value
Assert-Check 'Preferences menu puts weights after thresholds' (
    ($preferencesGroups.IndexOf('Пороги и ограничения') -ge 0) -and
    ($preferencesGroups.IndexOf('Веса') -gt $preferencesGroups.IndexOf('Пороги и ограничения'))
)
Assert-Check 'Facade lists weights after thresholds' (
    ($facadePreferences.IndexOf('пороги и ограничения') -ge 0) -and
    ($facadePreferences.IndexOf('веса') -gt $facadePreferences.IndexOf('пороги и ограничения'))
)

$crawl = if (Test-Path $crawlSkillPath) { Get-Content -Raw -Encoding UTF8 $crawlSkillPath } else { '' }
Assert-Check 'Skills do not use the interesting flag' (
    (-not $crawl.Contains('interesting')) -and (-not $manage.Contains('interesting'))
)
Assert-Check 'Cinema-crawl keeps only crawling' (
    (-not [regex]::IsMatch($crawl, '(?m)^## Режим `sources`')) -and
    (-not $crawl.Contains('настраивает источники')) -and
    (-not $crawl.Contains('создай его копией'))
)

Assert-Check 'Cinema-manage defines adapter format and owns config' (
    $manage.Contains('adapters/<source>.md') -and
    $manage.Contains('resolutionTokens') -and
    $manage.Contains('config/sources.yaml')
)

$crawlQualitySection = [regex]::Match($crawl, '(?ms)^## Множество качеств[^\r\n]*\r?\n(.*?)(?=^## )').Groups[1].Value
$preferencesQualitySection = [regex]::Match($preferencesSkill, '(?ms)^### Множество качеств[^\r\n]*\r?\n(.*?)(?=^#{2,3} )').Groups[1].Value
Assert-OrderedContains 'Cinema-crawl lists the quality set in order' $crawlQualitySection $qualitySet
Assert-OrderedContains 'Cinema-preferences lists the quality set in order' $preferencesQualitySection $qualitySet
$releaseTypeSynonyms = @('BDRemux', 'BDISO', 'BDMV', 'COMPLETE.BLURAY', 'BluRay x264', 'WEBRip', 'WEB-DLRip', 'WEB', 'HDRip', 'HC HD-Rip', 'BRRip', 'PDTV', 'DSRip', 'TVRip')
Assert-ContainsAll 'Cinema-crawl maps release type synonyms' $crawl $releaseTypeSynonyms
Assert-Check 'Cinema-crawl resolves both axes before IMDb and equates 1080i' (
    $crawl.Contains('releaseType') -and
    $crawl.Contains('resolution') -and
    $crawl.Contains('для каждой оси') -and
    $crawl.Contains('страницу читай, если какая-то ось не найдена') -and
    $crawl.Contains('при нескольких токенах вида') -and
    $crawl.Contains('1080i') -and
    $crawl.Contains('unverified') -and
    $crawl.Contains('до запроса к IMDb')
)

$qualitySection = [regex]::Match($spec, '(?ms)^## Критерии[ \t]*\r?\n(.*?)(?=^## )').Groups[1].Value
Assert-Check 'Quality criterion defines the quality set and unverified' (
    $qualitySection.Contains('allowedQualities') -and
    $qualitySection.Contains('Quality set') -and
    $qualitySection.Contains('unverified') -and
    (-not $qualitySection.Contains('minQuality'))
)
Assert-Check 'Spec points to the quality set in the crawl contract' (
    $spec.Contains('cinema-crawl/SKILL.md') -and
    $spec.Contains('observation-тикете 08')
)
$reportReasons = @('вид не разрешён', 'разрешение не разрешено', 'вид или разрешение неизвестны')
Assert-ContainsAll 'Facade separates three quality rejection reasons' $facade $reportReasons
Assert-ContainsAll 'Spec separates three quality rejection reasons' $spec $reportReasons
Assert-Check 'Quality reasons stay in the report, not in the facade' (
    (-not $spec.Contains('Причина определяется по оси')) -and
    (-not $facade.Contains('Причина определяется по оси'))
)
$glossaryPath = Join-Path $root 'GLOSSARY.md'
$glossary = if (Test-Path $glossaryPath) { Get-Content -Raw -Encoding UTF8 $glossaryPath } else { '' }
Assert-ContainsAll 'Glossary defines quality set, release type and resolution' $glossary @('Quality set', 'Release type', 'Resolution')
Assert-Check 'Glossary drops quality threshold' (-not $glossary.Contains('Quality threshold'))
$allDocs = @($docs) + @($crawl, $manage, $preferencesSkill, $preferencesExample) + @($adapters | ForEach-Object { Get-Content -Raw -Encoding UTF8 $_.FullName })
$staleQuality = @('minQuality', 'Quality threshold', 'нижняя граница', 'верхняя граница')
Assert-Check 'No stale quality threshold or boundaries' (
    (@($allDocs | Where-Object { $text = $_; @($staleQuality | Where-Object { $text.Contains($_) }).Count -gt 0 })).Count -eq 0
)
Assert-Check 'Quality criterion reads name first and runs before IMDb' (
    $qualitySection.Contains('сначала в названии') -and
    $qualitySection.Contains('страницу не загружай') -and
    $qualitySection.Contains('до запроса к IMDb') -and
    $qualitySection.Contains('Work остаётся открытым')
)
Assert-Check 'Cinema-crawl reads the page only for a missing axis' (
    $crawl.Contains('для каждой оси') -and
    $crawl.Contains('сначала в названии') -and
    $crawl.Contains('страницу не читай') -and
    $crawl.Contains('до запроса к IMDb')
)
Assert-Check 'Facade points to the quality criterion details' (
    $facade.Contains('Критерий качества (вид и разрешение)')
)
$tokenLookupDocs = @($manage) + @($adapters | ForEach-Object { Get-Content -Raw -Encoding UTF8 $_.FullName })
Assert-Check 'Adapter contract reads both axes name before page' (
    (@($tokenLookupDocs | Where-Object {
        -not ($_.Contains('сначала искать в `name`') -and $_.Contains('releaseType') -and $_.Contains('releaseTypeTokens') -and $_.Contains('resolution'))
    })).Count -eq 0 -and
    (@($tokenLookupDocs | Where-Object { $_.Contains('приоритет у `page`') })).Count -eq 0
)

$modes = @('`setup`', '`sources`', '`preferences`', '`scan`', '`review`', '`status`')
Assert-ContainsAll 'All six modes' $facade $modes

$steps = @('cinema-crawl', 'cinema-imdb', 'cinema-triage', 'cinema-rank', 'cinema-report')
$indices = @($steps | ForEach-Object { $facade.IndexOf('`' + $_ + '`') })
Assert-Check 'Pipeline steps present' ((@($indices | Where-Object { $_ -lt 0 })).Count -eq 0)
Assert-Check 'Pipeline order' (($indices -join ',') -eq (($indices | Sort-Object) -join ','))

$names = @($docs | ForEach-Object { [regex]::Matches($_, 'cinema-[a-z-]+') } | ForEach-Object { $_.Value } | Where-Object { $_ -ne 'cinema-observations' } | Sort-Object -Unique)
Assert-Check 'Internal names are two words' ((@($names | Where-Object { $_ -notmatch '^cinema-[a-z]+$' })).Count -eq 0)

$stale = @('cinema-crawl-source', 'cinema-imdb-lookup', 'cinema-release-triage', 'cinema-match-and-rank')
Assert-Check 'No stale internal names' ((@($docs | Where-Object { $text = $_; @($stale | Where-Object { $text.Contains($_) }).Count -gt 0 })).Count -eq 0)
Assert-Check 'No stale ratingWeight key' ((@($docs | Where-Object { $_.Contains('ratingWeight') })).Count -eq 0)

$specNames = @([regex]::Matches($spec, 'cinema-[a-z-]+') | ForEach-Object { $_.Value } | Where-Object { $_ -ne 'cinema-observations' } | Sort-Object -Unique)
Assert-Check 'Facade and spec agree on internal names' (($names -join ',') -eq ($specNames -join ','))

Assert-Check 'Facade avoids glossary synonyms' ((-not $facade.Contains('фильтр')) -and (-not $facade.Contains('отзыв')))

$observationTicketPath = Join-Path $root '.scratch/cinema-observations/issues/08-quality-range-and-release-types.md'
$observationTicket = if (Test-Path $observationTicketPath) { Get-Content -Raw -Encoding UTF8 $observationTicketPath } else { '' }
Assert-OrderedContains 'Observation ticket records the quality set in order' $observationTicket $qualitySet
Assert-Check 'Observation ticket is done' ([regex]::IsMatch($observationTicket, '(?m)^Status:\s*done\s*$'))

if ($failures.Count -gt 0) {
    Write-Host ("{0} check(s) failed." -f $failures.Count)
    exit 1
}
Write-Host 'All skill checks passed.'
