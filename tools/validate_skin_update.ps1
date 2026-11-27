[CmdletBinding()]
param(
    [string[]]$SkinId = @(),
    [string]$OfficialScriptsZip = "",
    [string]$ModRoot = "",
    [switch]$Fast
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot '_skin_common.ps1')

if ([string]::IsNullOrWhiteSpace($OfficialScriptsZip)) {
    $OfficialScriptsZip = $script:DefaultOfficialScriptsZip
}
$modRoot = Resolve-ModRoot -ModRoot $ModRoot -ToolsDir $PSScriptRoot
$gitSafeArgs = @('-c', "safe.directory=$modRoot")
$failures = [Collections.Generic.List[string]]::new()
$warnings = [Collections.Generic.List[string]]::new()
$SkinId = @($SkinId | ForEach-Object { $_ -split ',' } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })

function Add-Failure {
    param([string]$Message)
    $failures.Add($Message)
    Write-Output "FAIL: $Message"
}

function Add-Warning {
    param([string]$Message)
    $warnings.Add($Message)
    Write-Output "WARN: $Message"
}

function Get-DuplicateSkinNames {
    param([string]$Path)

    $text = Get-Content -LiteralPath $Path -Raw
    [regex]::Matches($text, 'CreatePrefabSkin\("([^"]+)"') |
        ForEach-Object { Remove-CustomPrefix $_.Groups[1].Value } |
        Group-Object |
        Where-Object Count -gt 1
}

function Get-DynamicAssetPaths {
    param([string[]]$Paths)

    foreach ($path in $Paths) {
        $text = Get-Content -LiteralPath $path -Raw
        [regex]::Matches($text, 'Asset\("DYNAMIC_ANIM",\s*"([^"]+)"\)') |
            ForEach-Object { $_.Groups[1].Value }
    }
}

function Get-AllAssetPaths {
    param([string[]]$Paths)

    foreach ($path in $Paths) {
        $text = Get-Content -LiteralPath $path -Raw
        [regex]::Matches($text, 'Asset\("(?:DYNAMIC_ANIM|PKGREF)",\s*"([^"]+)"\)') |
            ForEach-Object { $_.Groups[1].Value }
    }
}

function Get-BuildNameFromDynamicZip {
    param([string]$Path)

    $archive = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $entry = $archive.Entries |
            Where-Object { $_.FullName -eq 'build.bin' -or $_.FullName.EndsWith('/build.bin') } |
            Select-Object -First 1
        if (-not $entry) {
            throw "build.bin not found"
        }

        $stream = $entry.Open()
        try {
            $memory = [IO.MemoryStream]::new()
            try {
                $stream.CopyTo($memory)
                $data = $memory.ToArray()
            }
            finally {
                $memory.Dispose()
            }
        }
        finally {
            $stream.Dispose()
        }

        if ($data.Length -lt 20 -or [Text.Encoding]::ASCII.GetString($data, 0, 4) -ne 'BILD') {
            throw "invalid BILD header"
        }

        $nameLength = [BitConverter]::ToInt32($data, 0x10)
        if ($nameLength -lt 1 -or 0x14 + $nameLength -gt $data.Length) {
            throw "invalid build name length"
        }

        return [Text.Encoding]::ASCII.GetString($data, 0x14, $nameLength)
    }
    finally {
        $archive.Dispose()
    }
}

Push-Location $modRoot
try {
    Write-Output "== Normalized coverage =="
    $coverageScript = Join-Path $PSScriptRoot 'compare_missing_skins.ps1'
    if (-not (Test-Path -LiteralPath $coverageScript)) {
        Add-Failure "Missing coverage script: $coverageScript"
    }
    else {
        $coverageOutput = & $coverageScript -OfficialScriptsZip $OfficialScriptsZip -ModRoot $modRoot
        $coverageOutput | ForEach-Object { Write-Output $_ }
        $coverageText = $coverageOutput -join "`n"

        if ($coverageText -notmatch 'MISSING_PREFAB_SKINS=0(?:\r?\n|$)') {
            Add-Failure "Normalized prefab coverage is not complete."
        }

        if ($coverageText -notmatch 'MISSING_CUSTOM_PREFAB_SKINS=0(?:\r?\n|$)') {
            Add-Failure "Active custom layer prefab coverage is not complete."
        }

        if ($coverageText -notmatch 'MISSING_CLOTHING_KEYS=5(?:\r?\n|$)') {
            Add-Failure "Clothing residual count is not the expected five structural keys."
        }

        foreach ($structuralKey in $script:ExpectedStructuralClothingKeys) {
            if ($coverageText -notmatch "(?m)^- $([regex]::Escape($structuralKey))$") {
                Add-Failure "Expected structural clothing key is absent: $structuralKey"
            }
        }
    }

    Write-Output "`n== Full definition and category comparisons =="
    foreach ($comparison in @('compare_skin_definitions.ps1', 'compare_skin_categories.ps1', 'compare_clothing_definitions.ps1')) {
        $comparisonPath = Join-Path $PSScriptRoot $comparison
        & powershell -NoProfile -ExecutionPolicy Bypass -File $comparisonPath -OfficialScriptsZip $OfficialScriptsZip -ModRoot $modRoot
        if ($LASTEXITCODE -ne 0) {
            Add-Failure "$comparison reported differences."
        }
    }

    Write-Output "`n== PREFAB_SKINS table structure =="
    $prefabSkinsPath = Join-Path $modRoot 'scripts\prefabskins.lua'
    $prefabLines = Get-Content -LiteralPath $prefabSkinsPath
    $badTableStarts = 0
    for ($index = 0; $index -lt $prefabLines.Count; $index++) {
        if ($prefabLines[$index] -notmatch '^\s*[A-Za-z_][A-Za-z0-9_]*\s*=\s*$') {
            continue
        }

        $next = $index + 1
        while ($next -lt $prefabLines.Count -and $prefabLines[$next] -match '^\s*(?:--.*)?$') {
            $next++
        }

        if ($next -ge $prefabLines.Count -or $prefabLines[$next] -notmatch '^\s*\{') {
            $badTableStarts++
            Add-Failure "Malformed table assignment near scripts/prefabskins.lua:$($index + 1)"
        }
    }
    if ($badTableStarts -eq 0) {
        Write-Output "PASS: prefabskin table starts are structurally valid."
    }

    Write-Output "`n== Lua delimiter balance =="
    $luaCheckFiles = @(
        'modinfo.lua',
        'scripts\prefabskin.lua',
        'scripts\prefabskins.lua',
        'scripts\prefabs\skinprefabs.lua',
        'scripts\prefabs\kleiskinprefabs.lua',
        'scripts\clothing_curios.lua'
    )
    $unbalancedLua = 0
    foreach ($relPath in $luaCheckFiles) {
        $fullPath = Join-Path $modRoot $relPath
        $balance = Test-LuaDelimiterBalance -Text (Read-Utf8Text -Path $fullPath)
        if (-not $balance.IsBalanced) {
            $unbalancedLua++
            Add-Failure "Unbalanced Lua delimiters in ${relPath}: ()=$($balance.Parens), {}=$($balance.Braces), []=$($balance.Brackets)"
        }
    }
    if ($unbalancedLua -eq 0) {
        Write-Output "PASS: all $($luaCheckFiles.Count) core Lua files have balanced delimiters."
    }

    Write-Output "`n== Duplicate prefab definitions =="
    $prefabDefinitionFiles = @(
        (Join-Path $modRoot 'scripts\prefabs\skinprefabs.lua'),
        (Join-Path $modRoot 'scripts\prefabs\kleiskinprefabs.lua')
    )
    foreach ($path in $prefabDefinitionFiles) {
        $duplicates = @(Get-DuplicateSkinNames -Path $path)
        $unexpected = @($duplicates | Where-Object { $_.Name -notin $script:KnownHistoricalDuplicateNames -or $_.Count -ne 2 })
        if ($unexpected.Count -gt 0) {
            foreach ($duplicate in $unexpected) {
                Add-Failure "Unexpected duplicate in $([IO.Path]::GetFileName($path)): $($duplicate.Name) x$($duplicate.Count)"
            }
        }

        $knownPresent = @($duplicates | Where-Object Name -in $script:KnownHistoricalDuplicateNames)
        if ($knownPresent.Count -gt 0) {
            Add-Warning "$([IO.Path]::GetFileName($path)) retains $($knownPresent.Count) known historical duplicate names."
        }
        else {
            Write-Output "PASS: no duplicate prefab definitions in $([IO.Path]::GetFileName($path))."
        }
    }

    Write-Output "`n== Asset references =="
    $assetSourceFiles = @(
        (Join-Path $modRoot 'scripts\prefabs\kleiskinprefabs.lua'),
        (Join-Path $modRoot 'scripts\clothing_curios.lua')
    )
    $assetPaths = @(Get-AllAssetPaths -Paths $assetSourceFiles | Sort-Object -Unique)
    $missingAssets = 0
    foreach ($assetPath in $assetPaths) {
        $resolvedPath = Join-Path $modRoot ($assetPath -replace '/', '\')
        if (-not (Test-Path -LiteralPath $resolvedPath)) {
            $missingAssets++
            Add-Failure "Missing asset reference: $assetPath"
        }
    }
    if ($missingAssets -eq 0) {
        Write-Output "PASS: all $($assetPaths.Count) DYNAMIC_ANIM/PKGREF references exist."
    }

    Write-Output "`n== Dynamic zip build names =="
    $dynamicZipPaths = @(Get-DynamicAssetPaths -Paths $assetSourceFiles | Where-Object { $_.EndsWith('.zip') } | Sort-Object -Unique)
    if ($Fast) {
        $changedZips = @(git @gitSafeArgs status --porcelain -- anim/dynamic |
            ForEach-Object {
                if ($_.Length -gt 3) { $_.Substring(3).Trim().Trim('"') }
            } |
            Where-Object { $_ -and $_.EndsWith('.zip') } |
            Sort-Object -Unique)
        $dynamicZipPaths = @($changedZips)
        Write-Output "Fast mode: validating $($dynamicZipPaths.Count) changed/untracked dynamic zip(s)."
    }

    $badBuildNames = 0
    foreach ($assetPath in $dynamicZipPaths) {
        $resolvedPath = Join-Path $modRoot ($assetPath -replace '/', '\')
        if (-not (Test-Path -LiteralPath $resolvedPath)) {
            continue
        }

        $expectedName = [IO.Path]::GetFileNameWithoutExtension($resolvedPath)
        try {
            $actualName = Get-BuildNameFromDynamicZip -Path $resolvedPath
            if ($actualName -ne $expectedName) {
                $badBuildNames++
                Add-Failure "Build name mismatch: $assetPath expected=$expectedName actual=$actualName"
            }
        }
        catch {
            $badBuildNames++
            Add-Failure "Cannot validate $assetPath ($($_.Exception.Message))"
        }
    }
    if ($badBuildNames -eq 0) {
        if ($Fast) {
            Write-Output "PASS: all $($dynamicZipPaths.Count) changed dynamic zip build names match their filenames (run without -Fast before final staging)."
        }
        else {
            Write-Output "PASS: all $($dynamicZipPaths.Count) dynamic zip build names match their filenames."
        }
    }

    if ($SkinId.Count -gt 0) {
        Write-Output "`n== Official reverse references =="
        if (-not (Test-Path -LiteralPath $OfficialScriptsZip)) {
            Add-Failure "Official scripts.zip not found: $OfficialScriptsZip"
        }
        else {
            $officialEntries = @(
                'scripts/prefabskins.lua',
                'scripts/prefabs/skinprefabs.lua',
                'scripts/clothing.lua',
                'scripts/prefabskin.lua',
                'scripts/skin_affinity_info.lua'
            )
            $officialTexts = Get-ZipEntriesText -ZipPath $OfficialScriptsZip -EntryPaths $officialEntries

            $officialBlocks = Get-PrefabSkinBlockMap -Text $officialTexts['scripts/prefabs/skinprefabs.lua']
            $mirrorText = Get-Content -LiteralPath (Join-Path $modRoot 'scripts\prefabs\skinprefabs.lua') -Raw
            $mirrorBlocks = Get-PrefabSkinBlockMap -Text $mirrorText
            $blocksToCompare = [Collections.Generic.HashSet[string]]::new()

            foreach ($id in $SkinId) {
                Write-Output "References for ${id}:"
                $referenceCount = 0
                foreach ($entry in $officialEntries) {
                    $lines = $officialTexts[$entry] -split "`r?`n"
                    for ($index = 0; $index -lt $lines.Count; $index++) {
                        if ($lines[$index].Contains($id)) {
                            $referenceCount++
                            Write-Output "  $entry`:$($index + 1): $($lines[$index].Trim())"
                        }
                    }
                }
                if ($referenceCount -eq 0) {
                    Add-Warning "No official reverse references found for $id."
                }

                foreach ($blockName in $officialBlocks.Keys) {
                    if ($officialBlocks[$blockName].Contains($id)) {
                        [void]$blocksToCompare.Add($blockName)
                    }
                }
            }

            Write-Output "`n== Referenced existing-definition fields =="
            foreach ($blockName in @($blocksToCompare) | Sort-Object) {
                if (-not $mirrorBlocks.ContainsKey($blockName)) {
                    Add-Failure "Official referenced skin is missing from mirror block map: $blockName"
                    continue
                }

                $blockFailuresBefore = $failures.Count
                foreach ($field in $script:TrackedSemanticFields) {
                    $officialValue = Get-SkinFieldSignature -Block $officialBlocks[$blockName] -Field $field
                    $mirrorValue = Get-SkinFieldSignature -Block $mirrorBlocks[$blockName] -Field $field
                    if ($officialValue -ne $mirrorValue) {
                        Add-Failure "Mirror field mismatch: $blockName.$field official=[$officialValue] mirror=[$mirrorValue]"
                    }
                }
                if ($failures.Count -eq $blockFailuresBefore) {
                    Write-Output "PASS: $blockName key fields match the official definition."
                }
            }
        }
    }

    Write-Output "`n== Version and Git preflight =="
    $modInfoText = Read-Utf8Text -Path (Join-Path $modRoot 'modinfo.lua')
    $versionMatch = [regex]::Match($modInfoText, '(?m)^version\s*=\s*"(V\d+\.\d+\.\d+)"\s*$')
    if (-not $versionMatch.Success) {
        Add-Failure "modinfo.lua version must use V<major>.<minor>.<patch>."
    }
    else {
        $currentVersion = $versionMatch.Groups[1].Value
        Write-Output "Current version: $currentVersion"

        $readmePath = Join-Path $modRoot 'README.md'
        if (Test-Path -LiteralPath $readmePath) {
            $readmeText = Read-Utf8Text -Path $readmePath
            $readmeVersionMatch = [regex]::Match($readmeText, '(V\d+\.\d+\.\d+)')
            if ($readmeVersionMatch.Success -and $readmeVersionMatch.Groups[1].Value -ne $currentVersion) {
                Add-Failure "README.md version ($($readmeVersionMatch.Groups[1].Value)) does not match modinfo.lua ($currentVersion)."
            }
            elseif ($readmeVersionMatch.Success) {
                Write-Output "PASS: README.md version matches modinfo.lua ($currentVersion)."
            }
        }

        $headModInfo = git @gitSafeArgs show HEAD:modinfo.lua 2>$null
        $headVersionMatch = [regex]::Match(($headModInfo -join "`n"), '(?m)^version\s*=\s*"(V\d+\.\d+\.\d+)"\s*$')
        $skinChanges = @(git @gitSafeArgs status --porcelain -- scripts anim)
        if ($skinChanges.Count -gt 0 -and $headVersionMatch.Success -and $headVersionMatch.Groups[1].Value -eq $currentVersion) {
            Add-Failure "Skin/code changes exist but modinfo.lua version was not bumped from HEAD."
        }
    }

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $diffCheck = @(git @gitSafeArgs diff --check 2>&1)
    $diffCheckExitCode = $LASTEXITCODE
    $stagedDiffCheck = @(git @gitSafeArgs diff --cached --check 2>&1)
    $stagedDiffCheckExitCode = $LASTEXITCODE
    $ErrorActionPreference = $previousErrorActionPreference
    if ($diffCheckExitCode -ne 0 -or $stagedDiffCheckExitCode -ne 0) {
        $diffCheck | ForEach-Object { Write-Output $_ }
        $stagedDiffCheck | ForEach-Object { Write-Output $_ }
        Add-Failure "Git whitespace checks reported errors in unstaged or staged changes."
    }
    else {
        Write-Output "PASS: git diff --check and git diff --cached --check"
    }

    $stagedPaths = @(git @gitSafeArgs diff --cached --name-only)
    $forbiddenStagedPaths = @(
        'CLAUDE_GUIDE.md',
        'blog.md'
    )
    $forbiddenStaged = @($stagedPaths | Where-Object { $_ -in $forbiddenStagedPaths })
    if ($forbiddenStaged.Count -gt 0) {
        foreach ($path in $forbiddenStaged) {
            Add-Failure "Ignored local note is staged: $path"
        }
    }
    elseif ($stagedPaths.Count -eq 0) {
        Write-Output "PASS: nothing is staged yet."
    }
    else {
        Write-Output "Staged paths:"
        $stagedPaths | ForEach-Object { Write-Output "  $_" }
    }

    Write-Output "`n== Summary =="
    Write-Output "warnings=$($warnings.Count)"
    Write-Output "failures=$($failures.Count)"
    if ($failures.Count -gt 0) {
        exit 1
    }

    Write-Output "VALIDATION_OK"
}
finally {
    Pop-Location
}
