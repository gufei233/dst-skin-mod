[CmdletBinding()]
param(
    [string]$OfficialScriptsZip = "",
    [string]$ModRoot = ""
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot '_skin_common.ps1')

if ([string]::IsNullOrWhiteSpace($OfficialScriptsZip)) {
    $OfficialScriptsZip = $script:DefaultOfficialScriptsZip
}
$ModRoot = Resolve-ModRoot -ModRoot $ModRoot -ToolsDir $PSScriptRoot

$modPrefabMirror = Join-Path $ModRoot "scripts\prefabs\skinprefabs.lua"
$modPrefabCustom = Join-Path $ModRoot "scripts\prefabs\kleiskinprefabs.lua"
$modClothing = Join-Path $ModRoot "scripts\clothing_curios.lua"

function Get-PrefabSkinNamesFromText {
    param([string]$Text)

    foreach ($match in [regex]::Matches($Text, 'CreatePrefabSkin\("([^"]+)"')) {
        $match.Groups[1].Value
    }
}

function Get-TopLevelKeysFromText {
    param([string]$Text)

    foreach ($match in [regex]::Matches($Text, '(?m)^\s*([A-Za-z0-9_]+)\s*=')) {
        $match.Groups[1].Value
    }
}

$officialEntries = Get-ZipEntriesText -ZipPath $OfficialScriptsZip -EntryPaths @(
    'scripts/prefabs/skinprefabs.lua',
    'scripts/clothing.lua'
)
$officialPrefabText = $officialEntries['scripts/prefabs/skinprefabs.lua']
$officialClothingText = $officialEntries['scripts/clothing.lua']

$mirrorNames = @(Get-PrefabSkinNamesFromText (Get-Content -LiteralPath $modPrefabMirror -Raw) | Sort-Object -Unique)
$customNormNames = @(Get-PrefabSkinNamesFromText (Get-Content -LiteralPath $modPrefabCustom -Raw) |
    ForEach-Object { Remove-CustomPrefix $_ } |
    Sort-Object -Unique)

$officialPrefabNames = @(Get-PrefabSkinNamesFromText $officialPrefabText | Sort-Object -Unique)
$modPrefabNames = @($mirrorNames + $customNormNames | Sort-Object -Unique)

$missingPrefabNames = @(Compare-Object -ReferenceObject $officialPrefabNames -DifferenceObject $modPrefabNames -PassThru |
    Where-Object { $_ -in $officialPrefabNames } |
    Sort-Object -Unique)

$expectedCustomNames = @($officialPrefabNames | Where-Object { -not (Test-IsExcludedFromCustomLayer $_) })
$missingCustomNames = @($expectedCustomNames | Where-Object { $_ -notin $customNormNames } | Sort-Object -Unique)

$officialClothingNames = @(Get-TopLevelKeysFromText $officialClothingText | Sort-Object -Unique)
$modClothingNames = @(Get-TopLevelKeysFromText (Get-Content -LiteralPath $modClothing -Raw) |
    ForEach-Object { Remove-CustomPrefix $_ } |
    Sort-Object -Unique)

$missingClothingNames = @(Compare-Object -ReferenceObject $officialClothingNames -DifferenceObject $modClothingNames -PassThru |
    Where-Object { $_ -in $officialClothingNames } |
    Sort-Object -Unique)

Write-Output ("OFFICIAL_PREFAB_SKINS=" + $officialPrefabNames.Count)
Write-Output ("MOD_PREFAB_SKINS_NORMALIZED=" + $modPrefabNames.Count)
Write-Output ("MISSING_PREFAB_SKINS=" + $missingPrefabNames.Count)
Write-Output ("MOD_PREFAB_CUSTOM_NORMALIZED=" + $customNormNames.Count)
Write-Output ("MISSING_CUSTOM_PREFAB_SKINS=" + $missingCustomNames.Count)
Write-Output ""
Write-Output "Missing official prefab skin names:"
$missingPrefabNames | ForEach-Object { Write-Output ("- " + $_) }

if ($missingCustomNames.Count -gt 0) {
    Write-Output ""
    Write-Output "Official prefab skins missing from active custom layer (kleiskinprefabs.lua):"
    $missingCustomNames | ForEach-Object { Write-Output ("- " + $_) }
}

Write-Output ""
Write-Output ("OFFICIAL_CLOTHING_KEYS=" + $officialClothingNames.Count)
Write-Output ("MOD_CLOTHING_KEYS_NORMALIZED=" + $modClothingNames.Count)
Write-Output ("MISSING_CLOTHING_KEYS=" + $missingClothingNames.Count)
Write-Output ""
Write-Output "Missing official clothing-side names:"
$missingClothingNames | ForEach-Object { Write-Output ("- " + $_) }
