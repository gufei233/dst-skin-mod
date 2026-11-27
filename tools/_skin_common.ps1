# Shared constants and helper functions for DST Skin Mod comparison and validation tools.
# Dot-source from sibling scripts in `tools\`.

Add-Type -AssemblyName System.IO.Compression.FileSystem

$script:DefaultOfficialScriptsZip = "F:\SteamLibrary\steamapps\common\Don't Starve Together\data\databundles\scripts.zip"

$script:TrackedSemanticFields = @(
    'base_prefab',
    'type',
    'rarity',
    'rarity_modifier',
    'build_name_override',
    'normal_skin',
    'ghost_skin',
    'share_bigportrait_name',
    'linked_skinname',
    'granted_items',
    'prefabs',
    'fx_prefab',
    'skin_tags',
    'skin_sound',
    'init_fn'
)

$script:ExpectedStructuralClothingKeys = @(
    'CLOTHING',
    'CLOTHING_SFX',
    'CLOTHING_SYMBOLS',
    'footstep_layered',
    'HIDE_SYMBOLS'
)

$script:KnownHistoricalDuplicateNames = @(
    'researchlab2_science_resurrected',
    'wx78_ancient',
    'wx78_dronezap_gothic',
    'wx78_dronezap_gothic_overlay',
    'wx78_dronezap_jewelbox',
    'wx78_dronezap_jewelbox_overlay',
    'wx78_dronezapremote_gothic',
    'wx78_dronezapremote_jewelbox',
    'wx78_moduleremover_gothic',
    'wx78_moduleremover_jewelbox',
    'wx78_scanner_gothic',
    'wx78_scanner_gothic_item',
    'wx78_scanner_jewelbox',
    'wx78_scanner_jewelbox_item',
    'wx78_scanner_succeeded_gothic',
    'wx78_scanner_succeeded_jewelbox'
)

# Official prefab skins that intentionally have no `custom_` runtime entry
# (character `*_none` placeholders are excluded by suffix rule in addition to this list).
$script:KnownCustomLayerExclusions = @(
    'hermitcrab_coral',
    'hermitcrab_hairy',
    'hermitcrab_peacock',
    'hermitcrab_pointy',
    'hermithotspring_yule',
    'wall_ruins_thulecite2'
)

# Official skins whose custom-layer `granted_items` intentionally differs from official
# because the granted target is in `$KnownCustomLayerExclusions`.
$script:KnownCustomGrantedItemsDiffs = @(
    'wall_ruins_thulecite'
)

function Resolve-ModRoot {
    param(
        [string]$ModRoot,
        [string]$ToolsDir
    )

    if ([string]::IsNullOrWhiteSpace($ModRoot)) {
        return Split-Path -Parent $ToolsDir
    }
    return $ModRoot
}

function Get-ZipEntriesText {
    param(
        [string]$ZipPath,
        [string[]]$EntryPaths
    )

    if (-not (Test-Path -LiteralPath $ZipPath)) {
        throw "Official scripts.zip not found: $ZipPath"
    }

    $result = @{}
    $archive = [IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        foreach ($entryPath in $EntryPaths) {
            $entry = $archive.GetEntry($entryPath)
            if (-not $entry) {
                $entry = $archive.Entries | Where-Object { $_.FullName -eq $entryPath } | Select-Object -First 1
            }
            if (-not $entry) {
                throw "Zip entry not found: $entryPath"
            }

            $reader = [IO.StreamReader]::new($entry.Open())
            try {
                $result[$entryPath] = $reader.ReadToEnd()
            }
            finally {
                $reader.Dispose()
            }
        }
    }
    finally {
        $archive.Dispose()
    }

    return $result
}

function Get-ZipEntryText {
    param(
        [string]$ZipPath,
        [string]$EntryPath
    )

    $entries = Get-ZipEntriesText -ZipPath $ZipPath -EntryPaths @($EntryPath)
    return $entries[$EntryPath]
}

function Remove-CustomPrefix {
    param([string]$Name)

    if ($Name.StartsWith('custom_')) {
        return $Name.Substring(7)
    }
    return $Name
}

function Test-IsExcludedFromCustomLayer {
    param([string]$OfficialName)

    return ($OfficialName.EndsWith('_none') -or ($OfficialName -in $script:KnownCustomLayerExclusions))
}

function Get-PrefabSkinBlockMap {
    param([string]$Text)

    $blocks = @{}
    $pattern = '(?ms)table\.insert\(prefs,\s*CreatePrefabSkin\("(?<name>[^"]+)"\s*,.*?^\s*\}\)\)\s*$'
    foreach ($match in [regex]::Matches($Text, $pattern)) {
        # Keep the last definition because later duplicate entries are the runtime-relevant ones.
        $blocks[$match.Groups['name'].Value] = $match.Value
    }
    return $blocks
}

function Get-SkinFieldSignature {
    param(
        [string]$Block,
        [string]$Field,
        [switch]$StripCustomPrefix
    )

    $escapedField = [regex]::Escape($Field)
    $singleLineTable = [regex]::Match($Block, "(?m)^\s*$escapedField\s*=\s*\{(?<value>[^\r\n}]*)\}")
    if ($singleLineTable.Success) {
        $values = @([regex]::Matches($singleLineTable.Groups['value'].Value, '"([^"]+)"') |
            ForEach-Object {
                $v = $_.Groups[1].Value
                if ($StripCustomPrefix) { Remove-CustomPrefix $v } else { $v }
            })
        return ($values -join ',')
    }

    $multiLineTable = [regex]::Match($Block, "(?ms)^\s*$escapedField\s*=\s*\{(?<value>.*?)^\s*\},?\s*$")
    if ($multiLineTable.Success) {
        $values = @([regex]::Matches($multiLineTable.Groups['value'].Value, '"([^"]+)"') |
            ForEach-Object {
                $v = $_.Groups[1].Value
                if ($StripCustomPrefix) { Remove-CustomPrefix $v } else { $v }
            })
        return ($values -join ',')
    }

    $lineValue = [regex]::Match($Block, "(?m)^\s*$escapedField\s*=\s*(?<value>.+?)\s*$")
    if ($lineValue.Success) {
        $sig = ($lineValue.Groups['value'].Value -replace '\s+', ' ').Trim().TrimEnd(',').Trim()
        if ($StripCustomPrefix -and $sig -match '^"custom_([^"]+)"$') {
            return '"' + $Matches[1] + '"'
        }
        return $sig
    }

    return '<absent>'
}

function Get-TopLevelFieldNames {
    param([string]$Block)

    return @([regex]::Matches($Block, '(?m)^\t([A-Za-z_][A-Za-z0-9_]*)\s*=') |
        ForEach-Object { $_.Groups[1].Value } |
        Sort-Object -Unique)
}

function Get-DefinedLuaFunctions {
    param([string]$Text)

    $names = [Collections.Generic.HashSet[string]]::new()
    foreach ($pattern in @(
        '(?m)^(?:local\s+)?function\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(',
        '(?m)^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*function\s*\(',
        '(?m)^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*[A-Za-z_][A-Za-z0-9_]*_fn\b'
    )) {
        foreach ($match in [regex]::Matches($Text, $pattern)) {
            [void]$names.Add($match.Groups[1].Value)
        }
    }
    return $names
}

function Read-Utf8Text {
    param([string]$Path)

    return [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
}

function Test-LuaDelimiterBalance {
    param([string]$Text)

    # Strip Lua block comments, line comments, and single-line quoted string literals.
    $stripped = [regex]::Replace($Text, '--\[\[[\s\S]*?\]\]', '')
    $stripped = [regex]::Replace($stripped, '--[^\r\n]*', '')
    $stripped = [regex]::Replace($stripped, '"(?:\\.|[^"\\\r\n])*"', '""')
    $stripped = [regex]::Replace($stripped, "'(?:\\.|[^'\\\r\n])*'", "''")

    $parens = ([regex]::Matches($stripped, '\(')).Count - ([regex]::Matches($stripped, '\)')).Count
    $braces = ([regex]::Matches($stripped, '\{')).Count - ([regex]::Matches($stripped, '\}')).Count
    $brackets = ([regex]::Matches($stripped, '\[')).Count - ([regex]::Matches($stripped, '\]')).Count

    return [pscustomobject]@{
        IsBalanced = ($parens -eq 0 -and $braces -eq 0 -and $brackets -eq 0)
        Parens     = $parens
        Braces     = $braces
        Brackets   = $brackets
    }
}
