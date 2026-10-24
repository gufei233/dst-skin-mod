[CmdletBinding()]
param(
    [string]$OfficialScriptsZip = "F:\SteamLibrary\steamapps\common\Don't Starve Together\data\databundles\scripts.zip",
    [string]$ModRoot = ""
)

# Compare all official clothing rendering fields with the active custom entries.
# Assets, build remapping, affinity and inventory metadata intentionally differ.
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem
if ([string]::IsNullOrWhiteSpace($ModRoot)) {
    $ModRoot = Split-Path -Parent $PSScriptRoot
}

function Get-ClothingBlocks {
    param([string]$Text, [string]$Prefix)

    $blocks = @{}
    $pattern = '(?ms)^(?<indent>[ \t]+)' + [regex]::Escape($Prefix) + '(?<name>\w+)[ \t]*=[ \t]*\r?\n\k<indent>\{.*?^\k<indent>\},'
    foreach ($match in [regex]::Matches($Text, $pattern)) {
        $blocks[$match.Groups['name'].Value] = $match.Value
    }
    return $blocks
}

function Get-ClothingFields {
    param([string]$Block)

    $fields = @{}
    # Official rendering fields use one line, including nested symbol tables.
    foreach ($match in [regex]::Matches($Block, '(?m)^[ \t]+(?<name>\w+)[ \t]*=[ \t]*(?<value>[^\r\n]*),[ \t]*\r?$')) {
        $value = $match.Groups['value'].Value
        # Ignore formatting outside quoted strings, preserving string contents.
        $tokens = [regex]::Matches($value, '"(?:\\.|[^"\\])*"|\S')
        $fields[$match.Groups['name'].Value] = ($tokens | ForEach-Object Value) -join ''
    }
    return $fields
}

$archive = [IO.Compression.ZipFile]::OpenRead($OfficialScriptsZip)
try {
    $entry = $archive.GetEntry('scripts/clothing.lua')
    $reader = [IO.StreamReader]::new($entry.Open())
    try { $officialText = $reader.ReadToEnd() }
    finally { $reader.Dispose() }
}
finally { $archive.Dispose() }

$officialBlocks = Get-ClothingBlocks -Text $officialText -Prefix ''
$customText = Get-Content -LiteralPath (Join-Path $ModRoot 'scripts\clothing_curios.lua') -Raw
$customBlocks = Get-ClothingBlocks -Text $customText -Prefix 'custom_'
$metadataFields = @('release_group', 'build_name_override', 'rarity', 'rarity_modifier', 'marketable')
$problems = 0
Write-Output "OFFICIAL_CLOTHING_DEFINITIONS=$($officialBlocks.Count)"

foreach ($name in ($officialBlocks.Keys | Sort-Object)) {
    if (-not $customBlocks.ContainsKey($name)) {
        Write-Output "FAIL: official clothing missing from custom layer: $name"
        $problems++
        continue
    }
    $officialFields = Get-ClothingFields -Block $officialBlocks[$name]
    $customFields = Get-ClothingFields -Block $customBlocks[$name]
    foreach ($field in ($officialFields.Keys | Sort-Object)) {
        if ($field -in $metadataFields) { continue }
        if ($officialFields[$field] -ne $customFields[$field]) {
            Write-Output "FAIL: custom_$name.$field"
            Write-Output "        official=[$($officialFields[$field])]"
            Write-Output "        custom  =[$($customFields[$field])]"
            $problems++
        }
    }
}

Write-Output "problems=$problems"
if ($problems -gt 0) { exit 1 }
Write-Output "CLOTHING_OK"
