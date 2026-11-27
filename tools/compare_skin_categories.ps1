[CmdletBinding()]
param(
    [string]$OfficialScriptsZip = "",
    [string]$ModRoot = ""
)

# Category-map comparison between official `scripts/prefabskins.lua` and the mod
# `scripts/prefabskins.lua`.
#
# Name coverage alone cannot see a skin moved between prefab categories or a category
# the mod never created. This script compares the category -> members mapping instead.

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot '_skin_common.ps1')

if ([string]::IsNullOrWhiteSpace($OfficialScriptsZip)) {
    $OfficialScriptsZip = $script:DefaultOfficialScriptsZip
}
$ModRoot = Resolve-ModRoot -ModRoot $ModRoot -ToolsDir $PSScriptRoot

function Get-CategoryMap {
    param([string[]]$Lines)

    $map = [ordered]@{}
    $current = $null
    $inBody = $false

    for ($index = 0; $index -lt $Lines.Count; $index++) {
        $line = $Lines[$index]

        if (-not $inBody) {
            if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*$') {
                $candidate = $Matches[1]

                # Only treat the assignment as a category when the next code line opens a table.
                $next = $index + 1
                while ($next -lt $Lines.Count -and $Lines[$next] -match '^\s*(?:--.*)?$') { $next++ }
                if ($next -lt $Lines.Count -and $Lines[$next] -match '^\s*\{') {
                    $current = $candidate
                    $inBody = $true
                }
            }
            continue
        }

        if ($line -match '^\s*\}\s*,?\s*$') {
            if ($null -ne $current -and -not $map.Contains($current)) {
                $map[$current] = [Collections.Generic.List[string]]::new()
            }
            $current = $null
            $inBody = $false
            continue
        }

        foreach ($match in [regex]::Matches($line, '"([^"]+)"')) {
            if ($null -ne $current) {
                if (-not $map.Contains($current)) {
                    $map[$current] = [Collections.Generic.List[string]]::new()
                }
                $map[$current].Add($match.Groups[1].Value)
            }
        }
    }

    return $map
}

$officialText = Get-ZipEntryText -ZipPath $OfficialScriptsZip -EntryPath "scripts/prefabskins.lua"
$modText = Get-Content -LiteralPath (Join-Path $ModRoot 'scripts\prefabskins.lua') -Raw

$officialMap = Get-CategoryMap -Lines ($officialText -split "`r?`n")
$modMap = Get-CategoryMap -Lines ($modText -split "`r?`n")

Write-Output ("OFFICIAL_CATEGORIES=" + $officialMap.Count)
Write-Output ("MOD_CATEGORIES=" + $modMap.Count)

$problems = [Collections.Generic.List[string]]::new()

foreach ($key in $officialMap.Keys) {
    if (-not $modMap.Contains($key)) {
        $problems.Add("Category missing from mod: $key")
        Write-Output "FAIL: category missing from mod: $key"
        continue
    }

    $officialMembers = @($officialMap[$key] | Sort-Object -Unique)
    $modMembers = @($modMap[$key] | Sort-Object -Unique)

    $missing = @($officialMembers | Where-Object { $_ -notin $modMembers })
    $extra = @($modMembers | Where-Object { $_ -notin $officialMembers })

    if ($missing.Count -gt 0) {
        $problems.Add("Members missing in category ${key}: $($missing -join ', ')")
        Write-Output "FAIL: members missing in ${key}: $($missing -join ', ')"
    }
    if ($extra.Count -gt 0) {
        $problems.Add("Members not in official category ${key}: $($extra -join ', ')")
        Write-Output "FAIL: members not in official ${key}: $($extra -join ', ')"
    }
}

foreach ($key in $modMap.Keys) {
    if (-not $officialMap.Contains($key)) {
        $problems.Add("Category only in mod: $key")
        Write-Output "FAIL: category only in mod: $key"
    }
}

Write-Output "`n== Summary =="
Write-Output ("problems=" + $problems.Count)
if ($problems.Count -gt 0) {
    exit 1
}

Write-Output "CATEGORIES_OK"
