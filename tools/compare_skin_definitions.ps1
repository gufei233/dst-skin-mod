[CmdletBinding()]
param(
    [string]$OfficialScriptsZip = "",
    [string]$ModRoot = ""
)

# Full-definition comparison between official `scripts/prefabs/skinprefabs.lua`, the mod
# mirror `scripts/prefabs/skinprefabs.lua`, the active custom layer
# `scripts/prefabs/kleiskinprefabs.lua`, and helper functions in `scripts/prefabskin.lua`.
#
# Checks:
#   1. mirror name coverage        -- official names absent from mirror, and mirror-only names
#   2. mirror tracked field values -- value mismatches for `$TrackedSemanticFields`
#   3. mirror field-name sets      -- top-level fields present in only one side
#   4. custom-layer coverage & field parity -- active `custom_` entries match official
#      behaviour metadata (`base_prefab`, `type`, `rarity`, `rarity_modifier`, `skin_tags`,
#      `granted_items`, `skin_sound`)
#   5. `scripts/prefabskin.lua` helper coverage -- every `*_init_fn` referenced by prefab
#      definitions exists in the mod's `scripts/prefabskin.lua`

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot '_skin_common.ps1')

if ([string]::IsNullOrWhiteSpace($OfficialScriptsZip)) {
    $OfficialScriptsZip = $script:DefaultOfficialScriptsZip
}
$ModRoot = Resolve-ModRoot -ModRoot $ModRoot -ToolsDir $PSScriptRoot

$officialEntries = Get-ZipEntriesText -ZipPath $OfficialScriptsZip -EntryPaths @(
    'scripts/prefabs/skinprefabs.lua',
    'scripts/prefabskin.lua'
)
$officialText = $officialEntries['scripts/prefabs/skinprefabs.lua']
$officialHelperText = $officialEntries['scripts/prefabskin.lua']

$mirrorText = Get-Content -LiteralPath (Join-Path $ModRoot 'scripts\prefabs\skinprefabs.lua') -Raw
$customText = Get-Content -LiteralPath (Join-Path $ModRoot 'scripts\prefabs\kleiskinprefabs.lua') -Raw
$modHelperText = Get-Content -LiteralPath (Join-Path $ModRoot 'scripts\prefabskin.lua') -Raw

$officialBlocks = Get-PrefabSkinBlockMap -Text $officialText
$mirrorBlocks = Get-PrefabSkinBlockMap -Text $mirrorText
$customBlocks = Get-PrefabSkinBlockMap -Text $customText

$problems = [Collections.Generic.List[string]]::new()

Write-Output ("OFFICIAL_BLOCKS=" + $officialBlocks.Count)
Write-Output ("MIRROR_BLOCKS=" + $mirrorBlocks.Count)
Write-Output ("CUSTOM_BLOCKS=" + $customBlocks.Count)

Write-Output "`n== Name coverage (mirror) =="
$missingFromMirror = @($officialBlocks.Keys | Where-Object { -not $mirrorBlocks.ContainsKey($_) } | Sort-Object)
$mirrorOnly = @($mirrorBlocks.Keys | Where-Object { -not $officialBlocks.ContainsKey($_) } | Sort-Object)
if ($missingFromMirror.Count -eq 0 -and $mirrorOnly.Count -eq 0) {
    Write-Output "PASS: both layers define exactly the same $($officialBlocks.Count) skin names."
}
foreach ($name in $missingFromMirror) {
    $problems.Add("Official skin missing from mirror: $name")
    Write-Output "FAIL: official skin missing from mirror: $name"
}
foreach ($name in $mirrorOnly) {
    $problems.Add("Mirror-only skin name: $name")
    Write-Output "FAIL: mirror-only skin name: $name"
}

Write-Output "`n== Tracked field values (mirror) =="
$fieldMismatches = 0
foreach ($name in ($officialBlocks.Keys | Sort-Object)) {
    if (-not $mirrorBlocks.ContainsKey($name)) {
        continue
    }

    foreach ($field in $script:TrackedSemanticFields) {
        $officialValue = Get-SkinFieldSignature -Block $officialBlocks[$name] -Field $field
        $mirrorValue = Get-SkinFieldSignature -Block $mirrorBlocks[$name] -Field $field
        if ($officialValue -ne $mirrorValue) {
            $fieldMismatches++
            $problems.Add("Field mismatch: $name.$field")
            Write-Output "FAIL: $name.$field"
            Write-Output "        official=[$officialValue]"
            Write-Output "        mirror  =[$mirrorValue]"
        }
    }
}
if ($fieldMismatches -eq 0) {
    Write-Output "PASS: all $($script:TrackedSemanticFields.Count) tracked fields match across $($officialBlocks.Count) definitions."
}

Write-Output "`n== Complete field-name sets (mirror) =="
$fieldSetDiffs = [ordered]@{}
foreach ($name in ($officialBlocks.Keys | Sort-Object)) {
    if (-not $mirrorBlocks.ContainsKey($name)) {
        continue
    }

    $officialFields = Get-TopLevelFieldNames -Block $officialBlocks[$name]
    $mirrorFields = Get-TopLevelFieldNames -Block $mirrorBlocks[$name]
    foreach ($field in @($officialFields | Where-Object { $_ -notin $mirrorFields })) {
        $key = "official-only: $field"
        if (-not $fieldSetDiffs.Contains($key)) { $fieldSetDiffs[$key] = [Collections.Generic.List[string]]::new() }
        $fieldSetDiffs[$key].Add($name)
    }
    foreach ($field in @($mirrorFields | Where-Object { $_ -notin $officialFields })) {
        $key = "mirror-only: $field"
        if (-not $fieldSetDiffs.Contains($key)) { $fieldSetDiffs[$key] = [Collections.Generic.List[string]]::new() }
        $fieldSetDiffs[$key].Add($name)
    }
}
if ($fieldSetDiffs.Count -eq 0) {
    Write-Output "PASS: every mirrored block carries exactly the same top-level fields as official."
}
else {
    foreach ($key in $fieldSetDiffs.Keys) {
        $names = @($fieldSetDiffs[$key])
        $problems.Add("Field-set difference ($key) in $($names.Count) block(s)")
        Write-Output "FAIL: $key -> $($names.Count) block(s)"
        foreach ($name in $names) {
            Write-Output "        $name"
        }
    }
}

Write-Output "`n== Custom layer coverage and field parity =="
$customMissing = [Collections.Generic.List[string]]::new()
$customFieldMismatches = 0
$strictCustomFields = @('type', 'rarity', 'rarity_modifier', 'skin_tags')

foreach ($name in ($officialBlocks.Keys | Sort-Object)) {
    $customName = "custom_$name"
    if (-not $customBlocks.ContainsKey($customName)) {
        if (-not (Test-IsExcludedFromCustomLayer $name)) {
            $customMissing.Add($name)
            $problems.Add("Official skin missing from active custom layer: $customName")
            Write-Output "FAIL: missing active custom definition: $customName"
        }
        continue
    }

    $offBlock = $officialBlocks[$name]
    $cusBlock = $customBlocks[$customName]

    # base_prefab: allow intentional upgraded-chest remap used by prefabsPostInit/*.lua
    $offBase = Get-SkinFieldSignature -Block $offBlock -Field 'base_prefab'
    $cusBase = Get-SkinFieldSignature -Block $cusBlock -Field 'base_prefab'
    $allowedUpgradedChest = (
        ($name.StartsWith('dragonflychest_upgraded_') -and $offBase -eq '"dragonflychest"' -and $cusBase -eq '"chestupgrade_stacksize_taller_fx"') -or
        ($name.StartsWith('treasurechest_upgraded_') -and $offBase -eq '"treasurechest"' -and $cusBase -eq '"chestupgrade_stacksize_fx"')
    )
    if ($offBase -ne $cusBase -and -not $allowedUpgradedChest) {
        $customFieldMismatches++
        $problems.Add("Custom field mismatch: $customName.base_prefab")
        Write-Output "FAIL: $customName.base_prefab official=[$offBase] custom=[$cusBase]"
    }

    foreach ($field in $strictCustomFields) {
        $offVal = Get-SkinFieldSignature -Block $offBlock -Field $field
        $cusVal = Get-SkinFieldSignature -Block $cusBlock -Field $field
        if ($offVal -ne $cusVal) {
            $customFieldMismatches++
            $problems.Add("Custom field mismatch: $customName.$field")
            Write-Output "FAIL: $customName.$field official=[$offVal] custom=[$cusVal]"
        }
    }

    if ($name -notin $script:KnownCustomGrantedItemsDiffs) {
        $offGranted = Get-SkinFieldSignature -Block $offBlock -Field 'granted_items'
        $cusGranted = Get-SkinFieldSignature -Block $cusBlock -Field 'granted_items' -StripCustomPrefix
        if ($offGranted -ne $cusGranted) {
            $customFieldMismatches++
            $problems.Add("Custom field mismatch: $customName.granted_items")
            Write-Output "FAIL: $customName.granted_items official=[$offGranted] custom(normalized)=[$cusGranted]"
        }
    }
}

if ($customMissing.Count -eq 0 -and $customFieldMismatches -eq 0) {
    Write-Output "PASS: all $($customBlocks.Count) active custom entries match official coverage and tracked metadata."
}

Write-Output "`n== skin_sound coverage in the custom layer =="
$officialWithSound = @($officialBlocks.Keys | Where-Object { $officialBlocks[$_] -match '(?m)^\tskin_sound\s*=' } | Sort-Object)
$customMissingSound = @()
$customNoCounterpart = @()
foreach ($name in $officialWithSound) {
    $customName = "custom_$name"
    if (-not $customBlocks.ContainsKey($customName)) {
        $customNoCounterpart += $name
        continue
    }
    if ($customBlocks[$customName] -notmatch '(?m)^\s*skin_sound\s*=') {
        $customMissingSound += $name
    }
}
Write-Output "official definitions declaring skin_sound: $($officialWithSound.Count)"
if ($customMissingSound.Count -eq 0) {
    Write-Output "PASS: every custom_ counterpart declares skin_sound too."
}
foreach ($name in $customMissingSound) {
    $problems.Add("Custom entry lacks skin_sound: custom_$name")
    Write-Output "FAIL: custom_$name declares no skin_sound while official does."
}
foreach ($name in $customNoCounterpart) {
    Write-Output "WARN: $name declares skin_sound but has no custom_ entry."
}

Write-Output "`n== scripts/prefabskin.lua helper coverage =="
$modDefinedHelpers = Get-DefinedLuaFunctions -Text $modHelperText
$officialDefinedHelpers = Get-DefinedLuaFunctions -Text $officialHelperText

$calledHelpers = [Collections.Generic.HashSet[string]]::new()
foreach ($text in @($officialText, $customText)) {
    foreach ($match in [regex]::Matches($text, '\b([A-Za-z_][A-Za-z0-9_]*_init_fn)\s*\(')) {
        [void]$calledHelpers.Add($match.Groups[1].Value)
    }
}

$missingCalledHelpers = @($calledHelpers | Where-Object { -not $modDefinedHelpers.Contains($_) } | Sort-Object)
foreach ($helper in $missingCalledHelpers) {
    $problems.Add("Missing init helper in scripts/prefabskin.lua: $helper")
    Write-Output "FAIL: scripts/prefabskin.lua is missing referenced helper: $helper"
}

$missingOfficialHelpers = @($officialDefinedHelpers | Where-Object { -not $modDefinedHelpers.Contains($_) } | Sort-Object)
foreach ($helper in $missingOfficialHelpers) {
    if ($helper -notin $missingCalledHelpers) {
        Write-Output "WARN: official scripts/prefabskin.lua defines helper absent from mod: $helper"
    }
}

if ($missingCalledHelpers.Count -eq 0) {
    Write-Output "PASS: all $($calledHelpers.Count) referenced *_init_fn helpers are defined in scripts/prefabskin.lua."
}

Write-Output "`n== Summary =="
Write-Output ("problems=" + $problems.Count)
if ($problems.Count -gt 0) {
    exit 1
}

Write-Output "DEFINITIONS_OK"
