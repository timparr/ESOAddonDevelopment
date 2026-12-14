[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest
$sourceRoot = [System.IO.Path]::GetFullPath((Split-Path $PSScriptRoot -Parent))
$fixtureRoot = Join-Path $env:TEMP ("package-test-" + [guid]::NewGuid().ToString("N"))
$masRoot = Join-Path $fixtureRoot 'MAS'
$toolsRoot = Join-Path $masRoot 'Release Tools'
$profileRoot = Join-Path $masRoot 'Release Profiles'
$liveRoot = Join-Path $fixtureRoot "live"
$addonsRoot = Join-Path $liveRoot "AddOns"
$devRoot = Join-Path $addonsRoot "InventoryCompanion_DEV"
$candidate = Join-Path $addonsRoot "InventoryCompanion"
$savedVariablesDirectory = Join-Path $liveRoot "SavedVariables"
$savedVariables = Join-Path $savedVariablesDirectory "InventoryCompanion.lua"
$devSavedVariables = Join-Path $savedVariablesDirectory "InventoryCompanion_DEV.lua"
$script = Join-Path $toolsRoot 'PackageRelease.ps1'
$manifest = Join-Path $devRoot 'InventoryCompanion_DEV.txt'
$masAddonRoot = Join-Path $masRoot 'AddOns\InventoryCompanion'
$publishRoot = Join-Path $masAddonRoot 'Publish'
$currentRelease = Join-Path $publishRoot 'Current release'
$reviewPath = Join-Path $currentRelease 'ReleaseReview.md'
$statePath = Join-Path $publishRoot '.release-test\state.json'
. (Join-Path $PSScriptRoot 'ReleaseWaiver.ps1')
$passed = 0
$explorerFolders = [System.Collections.Generic.List[string]]::new()

function Start-Process {
    param([string]$FilePath, [string]$ArgumentList)
    if ($FilePath -ne "explorer.exe") { throw "Unexpected process launch: $FilePath" }
    $explorerFolders.Add($ArgumentList.Trim('"'))
}

function Get-Process {
    param([string[]]$Name, [string]$ErrorAction)
    throw "Packaging must not require ESO to be closed."
}

function Assert([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
    $script:passed++
}

function Assert-Fails([scriptblock]$Command, [string]$ExpectedMessage) {
    try {
        & $Command | Out-Null
    } catch {
        Assert ($_.Exception.Message -like "*$ExpectedMessage*") "Unexpected failure: $($_.Exception.Message)"
        return
    }
    throw "Expected failure containing: $ExpectedMessage"
}

function Complete-ReviewTemplate([string]$Template, [string]$Version, [string]$RuntimeIdentity) {
    $result = $Template.
        Replace("<YYYY-MM-DDTHH:mm:ssZ>", "2000-01-01T00:00:00Z").
        Replace("Status: [Not Approved]", "Status: [Approved to Test]").
        Replace("<AI assistant and model name, if available; do not guess>", "Synthetic fixture").
        Replace("<add-on name>", "InventoryCompanion").
        Replace("<DEV commit or source identity>", "synthetic-source").
        Replace("<approved report location, source/candidate version and identity, review date; NONE for a full review without a baseline>",
            "Synthetic approved baseline report; version 1.0.0; SHA256 fixture; 2000-01-01").
        Replace("<DELTA or FULL>", "DELTA").
        Replace("<agreed major.minor.patch version>", $Version).
        Replace("<COMPLETE - findings present / COMPLETE - no findings / INCOMPLETE>", "COMPLETE - no findings").
        Replace("<Summary of the report.>", "Synthetic packaging report summary.").
        Replace("- <Finding and evidence, or ""No findings identified in the assessed scope."">",
            "- No findings identified in the assessed scope.").
        Replace("- <List only review-form criteria whose result is PENDING, and state that each requires test deployment. Tests and metrics may appear only as missing evidence for a criterion, not as standalone items. Use ""- None."" when no review criteria are pending.>",
            "- None.").
        Replace("<Recommend the next major.minor.patch version and briefly explain why, based on the cumulative changes. Mark PENDING until the author agrees the version; a recommendation is not agreement or authorization to change metadata.>",
            "Recommend version $Version for this synthetic fixture.").
        Replace("- <x>/<y> synthetic tests passed, or PENDING until run", "- 1/1 synthetic tests passed (fixture)").
        Replace("- <x>/<y> user driven unit tests passed, or PENDING until the Debug Key autotests run in DEV",
            "- 1/1 user driven unit tests passed").
        Replace("- DEV UAT: PENDING until completed before Stage; record runtime identity and actual report",
            "- DEV UAT: PASS; runtime identity: $RuntimeIdentity; Synthetic fixture confirms normal DEV behavior.").
        Replace("- [ ] Record the reviewed DEV source identity and comparison baseline. Use DELTA for routine reviews with an identifiable approved baseline; explain FULL for a first baseline, unavailable/unverifiable baseline, broad architectural changes, or a specific concern requiring complete inspection. A previous ZIP or test report alone is not an approved source-review baseline.",
            "- [x] Record the reviewed DEV source identity and comparison baseline. Synthetic fixture.").
        Replace('- List the examined `.lua` and `.xml` files and the names of methods changed. Include relevant callers/data flows examined; use an appendix if the list is long. Do not list non-Lua/XML files in this section.',
            "- Synthetic fixture reviewed Core\Init.lua and its release version behavior.").
        Replace("(verbatim): No other code changes were present and so they were not rechecked.",
            "No other code changes were present and so they were not rechecked.")
    $lines = $result -split "\r?\n"
    $section = ""
    $checkHeaderSkipped = $false
    $documentationHeaderSkipped = $false
    for ($index = 0; $index -lt $lines.Count; $index++) {
        if ($lines[$index] -match '^### (.+)$') {
            $section = $Matches[1]
            if ($section -eq "Checks performed and results") { $checkHeaderSkipped = $false }
            if ($section -eq "Documentation review") { $documentationHeaderSkipped = $false }
            continue
        }
        if ($lines[$index] -notmatch '^\| .+ \|$' -or $lines[$index] -match '^\|[-| ]+\|$') {
            continue
        }
        $cells = @($lines[$index].Trim('|').Split('|') | ForEach-Object { $_.Trim() })
        if ($section -eq "Checks performed and results") {
            if (-not $checkHeaderSkipped) {
                $checkHeaderSkipped = $true
                continue
            }
            $cells[1] = "No"
            if ([string]::IsNullOrWhiteSpace($cells[2])) { $cells[2] = "PASS: synthetic fixture" }
            $lines[$index] = "| $($cells[0]) | $($cells[1]) | $($cells[2]) |"
        } elseif ($section -eq "Documentation review") {
            if (-not $documentationHeaderSkipped) {
                $documentationHeaderSkipped = $true
                continue
            }
            $cells[2] = "PASS: synthetic fixture"
            $lines[$index] = "| $($cells[0]) | $($cells[1]) | $($cells[2]) |"
        }
    }
    return ($lines -join "`r`n")
}

function Get-CandidateIdentity {
    $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
    $identity = (@($state.Candidate | ForEach-Object { "$($_.Path)|$($_.Hash)" } | Sort-Object) -join "`n")
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return [System.BitConverter]::ToString($sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($identity))).Replace("-", "")
    } finally { $sha.Dispose() }
}

function Set-ReviewCheckResult([string]$Content, [string]$CheckPrefix, [string]$Result) {
    $lines = $Content -split "\r?\n"
    $inCheckSection = $false
    for ($index = 0; $index -lt $lines.Count; $index++) {
        if ($lines[$index] -eq "### Checks performed and results") {
            $inCheckSection = $true
            continue
        }
        if ($lines[$index] -match '^### ') {
            $inCheckSection = $false
            continue
        }
        if ($inCheckSection -and $lines[$index].StartsWith("| $CheckPrefix")) {
            $cells = @($lines[$index].Trim('|').Split('|') | ForEach-Object { $_.Trim() })
            if ($cells.Count -ne 3) { throw "Unexpected review check row: $($lines[$index])" }
            $cells[2] = $Result
            $lines[$index] = "| $($cells[0]) | $($cells[1]) | $($cells[2]) |"
            return ($lines -join "`r`n")
        }
    }
    throw "Review check not found: $CheckPrefix"
}

function Set-ReviewPendingItems([string]$Content, [string[]]$Items) {
    $lines = [System.Collections.Generic.List[string]]::new()
    $sourceLines = $Content -split "\r?\n"
    $inPendingItems = $false
    foreach ($line in $sourceLines) {
        if ($line -eq "### Pending items") {
            $inPendingItems = $true
            $lines.Add($line)
            foreach ($item in $Items) { $lines.Add($item) }
            continue
        }
        if ($inPendingItems -and $line -match '^### ') {
            $inPendingItems = $false
        }
        if (-not $inPendingItems) { $lines.Add($line) }
    }
    if (-not ($sourceLines -contains "### Pending items")) {
        throw "Review Pending items section was not found."
    }
    return ($lines -join "`r`n")
}

function Set-PackageChecksPending([string]$Content) {
    $pendingItems = @(
        "- Package and installation (runtime files and archive contents): pending final package verification."
        "- Package and installation (exclusions): pending final package verification."
        "- Package and installation (required upload files): pending final package verification."
    )
    $Content = Set-ReviewCheckResult $Content `
        "**Package and installation:** Confirm the intended top-level" `
        "PENDING: final package verification."
    $Content = Set-ReviewCheckResult $Content `
        "**Package and installation:** Exclude executables" `
        "PENDING: final package verification."
    $Content = Set-ReviewCheckResult $Content `
        "**Package and installation:** Required upload files" `
        "PENDING: final package verification."
    return Set-ReviewPendingItems $Content $pendingItems
}

try {
    $null = New-Item -ItemType Directory -Path $toolsRoot, $profileRoot, $devRoot, $currentRelease -Force
    foreach ($directory in @('Processes\Templates', 'AddOns\InventoryCompanion\Publish\Archive',
        'AddOns\InventoryCompanion\Publish\.release-test', 'AddOns\Unrelated\Publish')) {
        $null = New-Item -ItemType Directory -Path (Join-Path $masRoot $directory) -Force
    }
    foreach ($toolName in @('PackageRelease.ps1', 'Publish-ESOUI.ps1', 'ReleaseWaiver.ps1', 'AddonProfile.ps1')) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $toolName) -Destination (Join-Path $toolsRoot $toolName)
    }
    foreach ($relativePath in @('Processes\Release.md', 'Processes\Templates\ReleaseReview.md',
        'Processes\Templates\HotfixReleaseWaiver.md')) {
        $destination = Join-Path $masRoot $relativePath
        $null = New-Item -ItemType Directory -Path (Split-Path $destination -Parent) -Force
        Copy-Item -LiteralPath (Join-Path $sourceRoot $relativePath) -Destination $destination
    }
    $profileText = [System.IO.File]::ReadAllText((Join-Path $sourceRoot 'Release Profiles\InventoryCompanion.psd1'))
    $profileText = $profileText.Replace('C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\InventoryCompanion_DEV', $devRoot)
    [System.IO.File]::WriteAllText((Join-Path $profileRoot 'InventoryCompanion.psd1'), $profileText)
    $script:profile = Get-AddonProfile -Name InventoryCompanion -ProfileRoot $profileRoot
    $sourceDocuments = @(
        'Project\Publishing\Source Documents\ReadMe-Header.bbcode'
        'Project\Publishing\Source Documents\ReadMe-Body.bbcode'
        'Project\Publishing\Source Documents\Changelog.bbcode'
    )
    foreach ($relativePath in $sourceDocuments) {
        $destination = Join-Path $devRoot $relativePath
        $null = New-Item -ItemType Directory -Path (Split-Path $destination -Parent) -Force
    }
    [System.IO.File]::WriteAllText((Join-Path $devRoot $sourceDocuments[0]), '[b]Synthetic addon[/b]')
    [System.IO.File]::WriteAllText((Join-Path $devRoot $sourceDocuments[1]), 'Synthetic fixture description.')
    [System.IO.File]::WriteAllText((Join-Path $devRoot $sourceDocuments[2]), '[b]Synthetic changes[/b]')
    $null = New-Item -ItemType Directory -Path (Join-Path $devRoot 'Core') -Force
    [System.IO.File]::WriteAllText((Join-Path $devRoot 'Core\LoadCheck.lua'), '-- synthetic load check')
    [System.IO.File]::WriteAllText((Join-Path $devRoot 'Bindings.xml'), '<Bindings />')
    [System.IO.File]::WriteAllText((Join-Path $devRoot 'Core\Development.lua'), '-- excluded synthetic development helper')
    $version = '1.2.3'
    $manifestLines = @(
        '## Title: InventoryCompanion [DEV] - Synthetic fixture'
        '## Version: 1.2.3'
        '## AddOnVersion: 10203'
        '## SavedVariables: InventoryCompanion_SavedVariables_dev InventoryCompanion_Diagnostics'
        'Core/LoadCheck.lua'
        'Bindings.xml'
        'Core/Init.lua'
    )
    [System.IO.File]::WriteAllLines($manifest, $manifestLines)
    $null = New-Item -ItemType Directory -Path (Join-Path $devRoot 'Core') -Force
    [System.IO.File]::WriteAllText((Join-Path $devRoot 'Core\Init.lua'), "    Name = `"InventoryCompanion_DEV`",`r`n    SettingsName = `"InventoryCompanion_SavedVariables_dev`",`r`n    Version = `"$version`",`r`n")
    $templateSource = Join-Path $masRoot 'Processes\Templates\ReleaseReview.md'
    $null = New-Item -ItemType Directory -Path $savedVariablesDirectory -Force
    Set-Content -LiteralPath $savedVariables -Value 'Synthetic release settings.' -Encoding UTF8
    Set-Content -LiteralPath $devSavedVariables -Value 'Synthetic development settings.' -Encoding UTF8
    $unrelatedTarget = Join-Path $masRoot 'AddOns\Unrelated\Publish\sentinel.txt'
    Set-Content -LiteralPath $unrelatedTarget -Value 'unrelated fixture target'
    $unrelatedTargetHash = (Get-FileHash -LiteralPath $unrelatedTarget -Algorithm SHA256).Hash

    $brokenProfileRoot = Join-Path $fixtureRoot 'Broken Profiles'
    $null = New-Item -ItemType Directory -Path $brokenProfileRoot
    [System.IO.File]::WriteAllText((Join-Path $brokenProfileRoot 'Broken.psd1'), "@{ SchemaVersion = 1; Name = 'Broken' }")
    $protectedTarget = Join-Path $masRoot 'AddOns\Broken\Publish\sentinel.txt'
    $null = New-Item -ItemType Directory -Path (Split-Path $protectedTarget -Parent) -Force
    Set-Content -LiteralPath $protectedTarget -Value 'must remain'
    $protectedTargetHash = (Get-FileHash -LiteralPath $protectedTarget -Algorithm SHA256).Hash
    Assert-Fails { & $script -Addon Broken -ProfileRoot $brokenProfileRoot -Action Stage } "missing required field"
    Assert ((Get-FileHash -LiteralPath $protectedTarget -Algorithm SHA256).Hash -eq $protectedTargetHash) "Missing profile fields changed the target."
    $invalidProfileText = $profileText.Replace('InventoryCompanion', 'BrokenInvalid').Replace("ManifestFileName = 'BrokenInvalid_DEV.txt'", "ManifestFileName = ''")
    [System.IO.File]::WriteAllText((Join-Path $brokenProfileRoot 'BrokenInvalid.psd1'), $invalidProfileText)
    $invalidTarget = Join-Path $masRoot 'AddOns\BrokenInvalid\Publish\sentinel.txt'
    $null = New-Item -ItemType Directory -Path (Split-Path $invalidTarget -Parent) -Force
    Set-Content -LiteralPath $invalidTarget -Value 'must remain'
    $invalidTargetHash = (Get-FileHash -LiteralPath $invalidTarget -Algorithm SHA256).Hash
    Assert-Fails { & $script -Addon BrokenInvalid -ProfileRoot $brokenProfileRoot -Action Stage } "empty, invalid, or non-absolute required path"
    Assert ((Get-FileHash -LiteralPath $invalidTarget -Algorithm SHA256).Hash -eq $invalidTargetHash) "Invalid profile fields changed the target."

    $secondRoot = Join-Path $fixtureRoot 'second-live\AddOns\SecondAddon_DEV'
    $null = New-Item -ItemType Directory -Path (Join-Path $secondRoot 'Runtime') -Force
    $secondProfileText = $profileText.Replace($devRoot, $secondRoot).Replace('InventoryCompanion', 'SecondAddon').Replace('AddonId = 4997', 'AddonId = 8765')
    $secondProfileText = $secondProfileText.Replace("InitPath = 'Core\Init.lua'", "InitPath = 'Runtime\Startup.lua'").Replace("LoadCheckPath = 'Core\LoadCheck.lua'", "LoadCheckPath = 'Runtime\Guard.lua'")
    $secondProfileText = $secondProfileText.Replace('SecondAddon_SavedVariables_dev', 'SecondAddon_Settings_dev').Replace('SecondAddon_SavedVariables', 'SecondAddon_Settings')
    [System.IO.File]::WriteAllText((Join-Path $profileRoot 'SecondAddon.psd1'), $secondProfileText)
    $secondProfile = Get-AddonProfile -Name SecondAddon -ProfileRoot $profileRoot
    [System.IO.File]::WriteAllText((Join-Path $secondRoot 'SecondAddon_DEV.txt'), "## Version: 2.4.0`r`nRuntime/Startup.lua`r`n")
    [System.IO.File]::WriteAllText((Join-Path $secondRoot 'Runtime\Startup.lua'), "    Name = `"SecondAddon_DEV`",`r`n    SettingsName = `"SecondAddon_Settings_dev`",`r`n")
    $secondIdentity = @(& $script -Addon SecondAddon -ProfileRoot $profileRoot -Action RuntimeIdentity)
    Assert (($secondIdentity -join "`n") -match 'DEV UAT runtime identity: [A-Fa-f0-9]{64}') "A second addon profile failed to calculate its runtime identity."
    $secondConverted = [System.Text.Encoding]::GetEncoding(28591).GetString((Convert-InstallationInit ([System.IO.File]::ReadAllBytes((Join-Path $secondRoot 'Runtime\Startup.lua'))) 'DEV' $secondProfile))
    Assert ($secondConverted.Contains('Name = "SecondAddon",') -and $secondConverted.Contains('SettingsName = "SecondAddon_Settings",')) "The second addon identity substitutions were not profile-driven."

    $header = [System.IO.File]::ReadAllText((Join-Path $devRoot $sourceDocuments[0])).TrimEnd()
    $body = [System.IO.File]::ReadAllText((Join-Path $devRoot $sourceDocuments[1])).TrimStart()
    [System.IO.File]::WriteAllText((Join-Path $currentRelease "ReadMe.bbcode"), "$header`r`n`r`n$body`r`n")
    Copy-Item -LiteralPath (Join-Path $devRoot $sourceDocuments[2]) -Destination (Join-Path $currentRelease "Changelog.bbcode")
    $template = Get-Content -LiteralPath $templateSource -Raw
    $runtimeIdentityOutput = @(& $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action RuntimeIdentity)
    $runtimeIdentityMatch = [regex]::Match(($runtimeIdentityOutput -join "`n"), 'DEV UAT runtime identity: ([A-Fa-f0-9]{64})')
    Assert $runtimeIdentityMatch.Success "RuntimeIdentity did not report a SHA256 identity."
    $devManifestBeforeIdentity = (Get-FileHash -LiteralPath $manifest).Hash
    Assert (-not (Test-Path -LiteralPath $candidate)) "RuntimeIdentity created a candidate."
    Assert (-not (Test-Path -LiteralPath (Join-Path $masAddonRoot "Saved Variable Backups"))) "RuntimeIdentity created SavedVariables backups."
    Assert ((Get-FileHash -LiteralPath $manifest).Hash -eq $devManifestBeforeIdentity) "RuntimeIdentity modified the DEV manifest."
    $review = Complete-ReviewTemplate $template $version $runtimeIdentityMatch.Groups[1].Value
    Set-Content -LiteralPath $reviewPath -Value $review -Encoding UTF8

    Set-Content -LiteralPath $reviewPath -Value $review.Replace("| See documentation review |", "| FAIL: See documentation review |") -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } "unresolved/failed check"
    Assert (-not (Test-Path -LiteralPath $candidate)) "Failed review created a candidate."
    Set-Content -LiteralPath $reviewPath -Value $review.Replace(
        "- No findings identified in the assessed scope.", "- Synthetic unresolved finding."
    ) -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } "complete these sections: Findings"
    Assert (-not (Test-Path -LiteralPath $candidate)) "Unresolved finding created a candidate."
    Set-Content -LiteralPath $reviewPath -Value $review -Encoding UTF8

    $originalManifest = [System.IO.File]::ReadAllBytes($manifest)
    $originalManifestText = Get-Content -LiteralPath $manifest -Raw
    foreach ($invalidVersion in @("1.2.100", "1.100.0", "0.0.0", "214749.0.0", "1.2.99")) {
        Set-Content -LiteralPath $manifest -Value ([regex]::Replace($originalManifestText, '(?m)^## Version: .+$', "## Version: $invalidVersion")) -NoNewline
        Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } "AddOnVersion encoding requires"
        Assert (-not (Test-Path -LiteralPath $candidate)) "Invalid version created a candidate."
    }
    [System.IO.File]::WriteAllBytes($manifest, $originalManifest)

    $initPath = Join-Path $devRoot "Core\Init.lua"
    $originalInitBytes = [System.IO.File]::ReadAllBytes($initPath)
    $originalInit = [System.Text.Encoding]::GetEncoding(28591).GetString($originalInitBytes)
    foreach ($lineEnding in @("`n", "`r`n")) {
        foreach ($withBom in @($false, $true)) {
            $prefix = if ($withBom) { [byte[]](0xEF, 0xBB, 0xBF) } else { [byte[]]@() }
            $text = "-- fixture$lineEnding    Name = `"InventoryCompanion_DEV`",$lineEnding    SettingsName = `"InventoryCompanion_SavedVariables_dev`",$lineEnding-- café"
            $inputBytes = [byte[]]($prefix + [System.Text.Encoding]::UTF8.GetBytes($text))
            Assert-Fails { Convert-InstallationInit $inputBytes "DEV" } 'missing mandatory parameters: AddonProfile'
            $releaseBytes = Convert-InstallationInit $inputBytes "DEV" $profile
            $roundtrip = Convert-InstallationInit $releaseBytes "Release" $profile
            Assert ([Convert]::ToBase64String($roundtrip) -ceq [Convert]::ToBase64String($inputBytes)) "Identity conversion did not preserve BOM, line endings and unrelated bytes."
            $sha = [System.Security.Cryptography.SHA256]::Create()
            try {
                $sourceHash = [BitConverter]::ToString($sha.ComputeHash($inputBytes)).Replace("-", "")
                $candidateFileHash = [BitConverter]::ToString($sha.ComputeHash($releaseBytes)).Replace("-", "")
            } finally { $sha.Dispose() }
            $runtimePaths = @("Core\Init.lua")
            $sourceRecords = @([pscustomobject]@{ Path = "Core\Init.lua"; Hash = $sourceHash })
            $candidateRecords = @([pscustomobject]@{ Path = "Core\Init.lua"; Hash = $candidateFileHash })
            Assert ((Get-HotfixRuntimeIdentity $sourceRecords $runtimePaths $profile) -eq (Get-HotfixRuntimeIdentity $candidateRecords $runtimePaths $profile $releaseBytes)) "Canonical runtime identity changed for equivalent bytes."
            Assert-Fails { Get-HotfixRuntimeIdentity $sourceRecords $runtimePaths $profile $releaseBytes } "do not match the frozen record"
            $changed = [byte[]]($releaseBytes + [byte[]]@(10))
            $sha = [System.Security.Cryptography.SHA256]::Create()
            try { $changedHash = [BitConverter]::ToString($sha.ComputeHash($changed)).Replace("-", "") } finally { $sha.Dispose() }
            $changedRecords = @([pscustomobject]@{ Path = "Core\Init.lua"; Hash = $changedHash })
            Assert ((Get-HotfixRuntimeIdentity $sourceRecords $runtimePaths $profile) -ne (Get-HotfixRuntimeIdentity $changedRecords $runtimePaths $profile $changed)) "Canonical identity concealed an unrelated Init change."
        }
    }
    foreach ($malformed in @(
        "    Name = `"wrong`",`n    SettingsName = `"InventoryCompanion_SavedVariables`","
        "    Name = `"InventoryCompanion`",`n    Name = `"InventoryCompanion`",`n    SettingsName = `"InventoryCompanion_SavedVariables`","
        "    Name = `"InventoryCompanion`",`n    SettingsName = `"wrong`","
        "    Name = `"InventoryCompanion`",`n    SettingsName = `"InventoryCompanion_SavedVariables`",`n    SettingsName = `"InventoryCompanion_SavedVariables`","
    )) {
        Assert-Fails { Convert-InstallationInit ([System.Text.Encoding]::UTF8.GetBytes($malformed)) "Release" $profile } "runtime identity assignment"
    }
    foreach ($case in @(
        @{ Path = $initPath; Text = $originalInit.Replace('    Name = "InventoryCompanion_DEV",', ''); Message = "runtime identity assignment" }
        @{ Path = $initPath; Text = $originalInit.Replace('    Name = "InventoryCompanion_DEV",', '    Name = "wrong",'); Message = "runtime identity assignment" }
        @{ Path = $initPath; Text = $originalInit.Replace('    Name = "InventoryCompanion_DEV",', "    Name = `"InventoryCompanion_DEV`",`n    Name = `"InventoryCompanion_DEV`","); Message = "runtime identity assignment" }
        @{ Path = $initPath; Text = $originalInit.Replace('    SettingsName = "InventoryCompanion_SavedVariables_dev",', ''); Message = "runtime identity assignment" }
        @{ Path = $initPath; Text = $originalInit.Replace('    SettingsName = "InventoryCompanion_SavedVariables_dev",', '    SettingsName = "wrong",'); Message = "runtime identity assignment" }
        @{ Path = $initPath; Text = $originalInit.Replace('    SettingsName = "InventoryCompanion_SavedVariables_dev",', "    SettingsName = `"InventoryCompanion_SavedVariables_dev`",`n    SettingsName = `"InventoryCompanion_SavedVariables_dev`","); Message = "runtime identity assignment" }
        @{ Path = $initPath; Text = $originalInit.Replace("    Version = `"$version`",", '    Version = "0.0.1",'); Message = "Runtime version must match" }
        @{ Path = $manifest; Text = $originalManifestText -replace '(?m)^## Title:.*\r?\n', ''; Message = "manifest Title" }
        @{ Path = $manifest; Text = $originalManifestText.Replace('InventoryCompanion [DEV]', 'wrong'); Message = "manifest Title" }
        @{ Path = $manifest; Text = $originalManifestText + "`n## Title: InventoryCompanion [DEV]"; Message = "manifest Title" }
        @{ Path = $manifest; Text = $originalManifestText -replace '(?m)^## SavedVariables:.*\r?\n', ''; Message = "manifest SavedVariables" }
        @{ Path = $manifest; Text = $originalManifestText.Replace('InventoryCompanion_SavedVariables_dev', 'wrong'); Message = "manifest SavedVariables" }
        @{ Path = $manifest; Text = $originalManifestText.Replace(' InventoryCompanion_Diagnostics', ''); Message = "manifest SavedVariables" }
        @{ Path = $manifest; Text = $originalManifestText + "`n## SavedVariables: InventoryCompanion_SavedVariables_dev InventoryCompanion_Diagnostics"; Message = "manifest SavedVariables" }
        @{ Path = $manifest; Text = $originalManifestText -replace '(?m)^Core[/\\]LoadCheck\.lua\r?\n', ''; Message = "Core\LoadCheck.lua before Core\Init.lua" }
    )) {
        [System.IO.File]::WriteAllBytes($case.Path, [System.Text.Encoding]::GetEncoding(28591).GetBytes($case.Text))
        Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } $case.Message
        Assert (-not (Test-Path -LiteralPath $candidate)) "Invalid identity created a candidate."
        Assert (-not (Test-Path -LiteralPath (Join-Path $masAddonRoot "Saved Variable Backups"))) "Invalid identity created backups."
        [System.IO.File]::WriteAllBytes($manifest, $originalManifest)
        [System.IO.File]::WriteAllBytes($initPath, $originalInitBytes)
    }

    $review = $review.
        Replace("Review status: COMPLETE - no findings", "Review status: COMPLETE - findings present").
        Replace("- No findings identified in the assessed scope.",
            "- **F-1 — ACCEPTED BY AUTHOR.** @Tim-P accepted for $version [review]: Synthetic wording limitation.`r`n- **F-2 — ACCEPTED BY AUTHOR.** @Tim-P accepted for $version [synthetic-tests 0/1]: Synthetic test failure.").
        Replace("- 1/1 synthetic tests passed", "- 0/1 synthetic tests passed")
    $review = [regex]::Replace($review,
        '(?m)^(\| `Project/Publishing/Source Documents/ReadMe-Body\.bbcode` \| [^\r\n]*\| )PASS: synthetic fixture( \|)\r?$',
        '$1ACCEPTED F-1: author accepted the wording limitation.$2')
    $review = Set-ReviewCheckResult $review "**Test discovery and coverage:** Identify existing test coverage" `
        "ACCEPTED F-2: author accepted the synthetic test failure."
    Assert ($review -match 'ACCEPTED F-1: author accepted') "Synthetic accepted finding was not linked to the documentation check."
    foreach ($case in @(
        @{ Text = $review.Replace("@Tim-P accepted", "@Tim-P proposed"); Message = "Findings" }
        @{ Text = $review.Replace("accepted for $version", "accepted for 0.0.0"); Message = "Findings" }
        @{ Text = $review.Replace("- **F-1 — ACCEPTED BY AUTHOR.**", "- **F-1 — RESOLVED. Synthetic fix.**`r`n- **F-1 — ACCEPTED BY AUTHOR.**"); Message = "Findings" }
        @{ Text = $review.Replace("ACCEPTED F-1:", "ACCEPTED F-99:"); Message = "Documentation review" }
        @{ Text = $review.Replace("ACCEPTED F-1:", "FAIL F-1:"); Message = "Documentation review" }
        @{ Text = $review.Replace("ACCEPTED F-1: author accepted the wording limitation.", "PASS: synthetic fixture"); Message = "Findings" }
        @{ Text = $review.Replace("[synthetic-tests 0/1]", "[review]"); Message = "failing synthetic tests without author acceptance" }
        @{ Text = $review.Replace("[synthetic-tests 0/1]", "[synthetic-tests 0/2]"); Message = "failing synthetic tests without author acceptance" }
        @{ Text = $review.Replace("- 0/1 synthetic tests passed", "- 2/1 synthetic tests passed"); Message = "synthetic unit-test pass/fail rate" }
        @{ Text = $review.Replace("- 1/1 user driven unit tests passed", "- 0/1 user driven unit tests passed"); Message = "All DEV user-driven unit tests must pass" }
    )) {
        Set-Content -LiteralPath $reviewPath -Value $case.Text -Encoding UTF8
        Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } $case.Message
        Assert (-not (Test-Path -LiteralPath $candidate)) "Invalid acceptance created a candidate."
    }
    $review = $review.Replace("Status: [Approved to Test]", "Status: [Not Approved]")
    Set-Content -LiteralPath $reviewPath -Value $review -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } "Release review Status"
    $review = $review.Replace("Status: [Not Approved]", "Status: [Approved to Test]")
    $review = Set-ReviewCheckResult $review `
        "**Package and installation:** Confirm the intended top-level" `
        "PENDING — TEST DEPLOYMENT REQUIRED: Candidate package verification follows staging."
    $review = Set-ReviewPendingItems $review @(
        "- **Package and installation (requires test deployment):** Candidate package verification follows staging."
    )
    Set-Content -LiteralPath $reviewPath -Value $review -Encoding UTF8

    $pendingDevUat = [regex]::Replace($review, '(?m)^- DEV UAT: PASS;.*$', "- DEV UAT: PENDING until completed.")
    Set-Content -LiteralPath $reviewPath -Value $pendingDevUat -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } "passing DEV UAT"
    Assert (-not (Test-Path -LiteralPath $candidate)) "Pending DEV UAT created a candidate."
    Assert (-not (Test-Path -LiteralPath (Join-Path $masAddonRoot "Saved Variable Backups"))) "Pending DEV UAT created SavedVariables backups."

    $wrongDevUatIdentity = [regex]::Replace(
        $review, '(?m)(^- DEV UAT: PASS; runtime identity: )[A-Fa-f0-9]{64}(;)',
        ('${1}' + ("0" * 64) + '${2}')
    )
    Set-Content -LiteralPath $reviewPath -Value $wrongDevUatIdentity -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } "runtime identity does not match the source being staged"
    Assert (-not (Test-Path -LiteralPath $candidate)) "Mismatched DEV UAT identity created a candidate."
    Assert (-not (Test-Path -LiteralPath (Join-Path $masAddonRoot "Saved Variable Backups"))) "Mismatched DEV UAT identity created SavedVariables backups."
    Set-Content -LiteralPath $reviewPath -Value $review -Encoding UTF8

    $null = New-Item -ItemType Directory -Path $candidate
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } "Refusing to overwrite"
    Remove-Item -LiteralPath $candidate
    $stageOutput = @(& $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage)
    Assert (($stageOutput -join "`n") -match "runtime version=$([regex]::Escape($version)), AddOnVersion=") "Staging did not identify the release version."
    Assert (($stageOutput -join "`n") -match "Only runtime files and the prepared combined ReadMe.bbcode") "Staging did not describe its limited file set."
    $backupDirectory = Join-Path $masAddonRoot "Saved Variable Backups"
    $releaseBackups = @(Get-ChildItem -LiteralPath $backupDirectory -Filter "InventoryCompanion_RELEASE-*.lua" -File)
    $devBackups = @(Get-ChildItem -LiteralPath $backupDirectory -Filter "InventoryCompanion_DEV-*.lua" -File)
    Assert ($releaseBackups.Count -eq 1 -and $devBackups.Count -eq 1) "Staging did not back up both SavedVariables files."
    Assert ((Get-FileHash -LiteralPath $savedVariables).Hash -eq (Get-FileHash -LiteralPath $releaseBackups[0].FullName).Hash) "Release SavedVariables backup differs from its source."
    Assert ((Get-FileHash -LiteralPath $devSavedVariables).Hash -eq (Get-FileHash -LiteralPath $devBackups[0].FullName).Hash) "DEV SavedVariables backup differs from its source."
    Assert (Test-Path -LiteralPath (Join-Path $candidate "ReadMe.bbcode")) "Staged combined README is missing."
    Assert (-not (Test-Path -LiteralPath (Join-Path $candidate "Changelog.bbcode"))) "Changelog was staged before UAT."
    Assert (-not (Test-Path -LiteralPath (Join-Path $candidate "UserManual.bbcode"))) "Obsolete manual was staged."
    Assert (-not (Test-Path -LiteralPath (Join-Path $candidate "currency-panel-settings.svg"))) "Manual resource was staged."
    Assert (-not (Test-Path -LiteralPath (Join-Path $candidate "Core\Development.lua"))) "Development bootstrap leaked into candidate."
    $releaseManifest = Get-Content -LiteralPath (Join-Path $candidate "InventoryCompanion.txt") -Raw
    $expectedManifest = $originalManifestText.Replace('InventoryCompanion [DEV]', 'InventoryCompanion').Replace('InventoryCompanion_SavedVariables_dev', 'InventoryCompanion_SavedVariables')
    Assert ($releaseManifest -ceq $expectedManifest) "Release manifest differs beyond identity substitutions."
    $expectedInitText = $originalInit.Replace('    Name = "InventoryCompanion_DEV",', '    Name = "InventoryCompanion",').
        Replace('    SettingsName = "InventoryCompanion_SavedVariables_dev",', '    SettingsName = "InventoryCompanion_SavedVariables",')
    $expectedInitBytes = [System.Text.Encoding]::GetEncoding(28591).GetBytes($expectedInitText)
    Assert ([Convert]::ToBase64String([System.IO.File]::ReadAllBytes((Join-Path $candidate "Core\Init.lua"))) -ceq [Convert]::ToBase64String($expectedInitBytes)) "Packaged Init changed beyond identity substitutions."
    foreach ($relativePath in @($manifestLines | ForEach-Object { $_.Trim().Replace('/', '\') } | Where-Object { $_ -and -not $_.StartsWith("#") -and -not $_.StartsWith("--") -and $_ -ne "Core\Init.lua" })) {
        Assert ((Get-FileHash -LiteralPath (Join-Path $candidate $relativePath)).Hash -eq (Get-FileHash -LiteralPath (Join-Path $devRoot $relativePath)).Hash) "Packaged runtime differs: $relativePath"
    }
    $releaseManifestBytes = [System.IO.File]::ReadAllBytes((Join-Path $candidate "InventoryCompanion.txt"))
    Assert (-not ($releaseManifestBytes.Length -ge 3 -and $releaseManifestBytes[0] -eq 0xEF -and
        $releaseManifestBytes[1] -eq 0xBB -and $releaseManifestBytes[2] -eq 0xBF)) "Release manifest contains a UTF-8 BOM."
    Assert ($releaseManifest -match "(?m)^## AddOnVersion: $([int]$version.Split('.')[0] * 10000 + [int]$version.Split('.')[1] * 100 + [int]$version.Split('.')[2])\s*$") "Release integer version is incorrect."
    $devManifestBytes = [System.IO.File]::ReadAllBytes($manifest)
    Assert (-not ($devManifestBytes.Length -ge 3 -and $devManifestBytes[0] -eq 0xEF -and
        $devManifestBytes[1] -eq 0xBB -and $devManifestBytes[2] -eq 0xBF)) "Updated DEV manifest contains a UTF-8 BOM."
    $devInitBytes = [System.IO.File]::ReadAllBytes((Join-Path $devRoot "Core\Init.lua"))
    Assert (-not ($devInitBytes.Length -ge 3 -and $devInitBytes[0] -eq 0xEF -and
        $devInitBytes[1] -eq 0xBB -and $devInitBytes[2] -eq 0xBF)) "Updated runtime version file contains a UTF-8 BOM."
    $candidateHash = Get-CandidateIdentity
    $stagedReview = Get-Content -LiteralPath $reviewPath -Raw
    Assert ($stagedReview -match "(?m)^Candidate SHA256: $candidateHash\s*$") "Candidate identity was not written into the review."
    Assert ($stagedReview -match "(?m)^Release version: $([regex]::Escape($version))\s*$") "Agreed release version was not recorded."

    $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
    $candidateFiles = @(Get-ChildItem -LiteralPath $candidate -File -Recurse | ForEach-Object {
        [pscustomobject]@{ Path = $_.FullName.Substring($candidate.Length + 1); Hash = (Get-FileHash -LiteralPath $_.FullName).Hash }
    })
    $tamperedRuntime = Join-Path $candidate "Core\Init.lua"
    $originalRuntime = [System.IO.File]::ReadAllBytes($tamperedRuntime)
    Add-Content -LiteralPath $tamperedRuntime -Value "`n-- synthetic tamper"
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "candidate files changed"
    [System.IO.File]::WriteAllBytes($tamperedRuntime, $originalRuntime)

    $changelogPath = Join-Path $currentRelease "Changelog.bbcode"
    [System.IO.File]::WriteAllText($changelogPath, "Final post-UAT changelog.")
    [System.IO.File]::WriteAllText((Join-Path $currentRelease "ReadMe.bbcode"), "Final post-UAT combined readme.")
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "Release review Status"
    $review = $stagedReview.Replace("Status: [Approved to Test]", "Status: [Not Approved]")
    $review = Set-PackageChecksPending $review
    Set-Content -LiteralPath $reviewPath -Value $review -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "actual release-candidate verification"
    $review = [regex]::Replace(
        $review, '(?m)^- Release candidate verification:.*$',
        "- Release candidate verification: PASS; Synthetic fixture confirmed the expected behavior."
    )
    Set-Content -LiteralPath $reviewPath -Value $review -Encoding UTF8
    $reviewMissingDevTests = $review.Replace(
        "- 1/1 user driven unit tests passed", "- User driven unit tests: PENDING before staging."
    )
    Set-Content -LiteralPath $reviewPath -Value $reviewMissingDevTests -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "DEV user-driven unit-test pass/fail rates"
    $reviewWithFailedUserTests = $review.Replace(
        "- 1/1 user driven unit tests passed", "- 0/1 user driven unit tests passed"
    )
    Set-Content -LiteralPath $reviewPath -Value $reviewWithFailedUserTests -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "All DEV user-driven unit tests must pass"
    $acceptedFailedUserTests = $reviewWithFailedUserTests.Replace(
        "- **F-2 — ACCEPTED BY AUTHOR.** @Tim-P accepted for $version [synthetic-tests 0/1]: Synthetic test failure.",
        "- **F-2 — ACCEPTED BY AUTHOR.** @Tim-P accepted for $version [synthetic-tests 0/1]: Synthetic test failure.`r`n- **F-3 — ACCEPTED BY AUTHOR.** @Tim-P accepted for $version [user-tests 0/1]: Synthetic user test failure."
    )
    $acceptedFailedUserTests = Set-ReviewCheckResult $acceptedFailedUserTests "**Test discovery and coverage:** Note significant gaps" `
        "ACCEPTED F-3: author accepted the user test failure."
    Set-Content -LiteralPath $reviewPath -Value $acceptedFailedUserTests -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "All DEV user-driven unit tests must pass"

    $review = Set-ReviewCheckResult $review `
        "**Core behavior and correctness:** Identify the add-on's main responsibilities" `
        "PENDING: synthetic non-package check."
    $review = Set-ReviewPendingItems $review @(
        "- Package and installation (runtime files and archive contents): pending final package verification."
        "- Package and installation (exclusions): pending final package verification."
        "- Package and installation (required upload files): pending final package verification."
        "- Core behavior and correctness: unresolved synthetic check."
    )
    Set-Content -LiteralPath $reviewPath -Value $review -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "Only the three package-verification checks"
    $review = Set-ReviewCheckResult $review `
        "**Core behavior and correctness:** Identify the add-on's main responsibilities" `
        "PASS: synthetic fixture"
    $review = Set-PackageChecksPending $review
    $review = $review.Replace(
        "- **F-2 — ACCEPTED BY AUTHOR.** @Tim-P accepted for $version [synthetic-tests 0/1]: Synthetic test failure.",
        "- **F-2 — ACCEPTED BY AUTHOR.** @Tim-P accepted for $version [synthetic-tests 0/1]: Synthetic test failure.`r`n- **F-3 — ACCEPTED BY AUTHOR.** @Tim-P accepted for $version [review]: Synthetic package-policy finding."
    )
    $review = Set-ReviewCheckResult $review `
        "**Package and installation:** Exclude executables" `
        "ACCEPTED F-3: author accepted the package-policy finding."
    $review = Set-ReviewPendingItems $review @(
        "- Package and installation (runtime files and archive contents): pending final package verification."
        "- Package and installation (required upload files): pending final package verification."
    )
    $wrongPendingItems = Set-ReviewPendingItems $review @(
        "- Package and installation (exclusions): pending final package verification."
        "- Package and installation (required upload files): pending final package verification."
    )
    Set-Content -LiteralPath $reviewPath -Value $wrongPendingItems -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "Pending items must identify"
    Set-Content -LiteralPath $reviewPath -Value ($review.Replace("ACCEPTED F-3:", "ACCEPTED F-99:")) -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "incomplete row"
    Set-Content -LiteralPath $reviewPath -Value $review -Encoding UTF8
    $approvedPendingReview = $review.Replace("Status: [Not Approved]", "Status: [Approved for Release]")
    Set-Content -LiteralPath $reviewPath -Value $approvedPendingReview -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "Release review Status must be"
    Set-Content -LiteralPath $reviewPath -Value $review -Encoding UTF8

    $devInit = Join-Path $devRoot "Core\Init.lua"
    $devManifestBeforeFinalize = (Get-FileHash -LiteralPath $manifest).Hash
    $devInitBeforeFinalize = (Get-FileHash -LiteralPath $devInit).Hash
    $archiveDirectory = Join-Path $publishRoot "Archive"
    $retainedZip = Join-Path $archiveDirectory "InventoryCompanion-v$version.zip"
    $null = New-Item -ItemType Directory -Path $archiveDirectory -Force
    [System.IO.File]::WriteAllText($retainedZip, "Existing release must be preserved.")
    $existingArchiveHash = (Get-FileHash -LiteralPath $retainedZip).Hash
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "Archived release already exists"
    Assert ((Get-FileHash -LiteralPath $retainedZip).Hash -eq $existingArchiveHash) "Finalization overwrote an existing archived release."
    Assert (-not (Test-Path -LiteralPath (Join-Path $candidate "Changelog.bbcode"))) "Archive collision changed the staged candidate."
    Remove-Item -LiteralPath $retainedZip
    $finalizeOutput = @(& $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize)
    $finalReview = Get-Content -LiteralPath $reviewPath -Raw
    Assert ($finalReview -match 'ACCEPTED F-3: author accepted the package-policy finding\.') "Finalization did not preserve the author-accepted package finding."
    $zip = Join-Path $currentRelease "InventoryCompanion-v$version.zip"
    Assert (Test-Path -LiteralPath $zip) "Finalization did not create the ZIP in Current release."
    $zipHash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    Assert ((Get-FileHash -LiteralPath $retainedZip -Algorithm SHA256).Hash -eq $zipHash) "Retained ZIP copy differs from Current release ZIP."
    $retainedFiles = @(Get-ChildItem -LiteralPath $archiveDirectory -Force)
    Assert ($retainedFiles.Count -eq 1 -and $retainedFiles[0].Name -eq (Split-Path $zip -Leaf)) "Archive must contain only the final ZIP, with no loose documents or versioned folder."
    Assert (-not (Test-Path -LiteralPath (Join-Path $devRoot "Project\Publishing\Packages"))) "Finalization recreated the obsolete Packages hierarchy."
    Assert ($finalizeOutput -contains "Archive SHA256: $zipHash") "Finalization did not report the archive hash."
    Assert ($finalizeOutput -contains "Candidate file-set SHA256: $candidateHash") "Finalization did not report the staged candidate hash."
    Assert ($finalizeOutput -contains "Final review: Approved for Release; package checks passed.") "Finalization did not report the completed review status."
    Assert ($explorerFolders.Count -eq 1 -and $explorerFolders[0] -eq $currentRelease) "Finalization did not open Current release for upload."
    Assert ((Get-FileHash -LiteralPath $manifest).Hash -eq $devManifestBeforeFinalize) "Finalization changed DEV manifest metadata."
    Assert ((Get-FileHash -LiteralPath $devInit).Hash -eq $devInitBeforeFinalize) "Finalization changed DEV runtime metadata."
    Assert ((Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json).Completed) "Finalization did not mark the test complete."
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize } "already finalized"

    $extracted = Join-Path $fixtureRoot "extracted"
    Expand-Archive -LiteralPath $zip -DestinationPath $extracted
    $extractedAddon = Join-Path $extracted "InventoryCompanion"
    $packagedFiles = @(Get-ChildItem -LiteralPath $extractedAddon -File -Recurse)
    $expectedPaths = @((Get-ChildItem -LiteralPath $candidate -File -Recurse | ForEach-Object { $_.FullName.Substring($candidate.Length + 1) }) | Sort-Object)
    $actualPaths = @($packagedFiles | ForEach-Object { $_.FullName.Substring($extractedAddon.Length + 1) } | Sort-Object)
    Assert (@(Compare-Object $expectedPaths $actualPaths).Count -eq 0) "ZIP entries do not match the finalized test installation."
    foreach ($file in $packagedFiles) {
        $relativePath = $file.FullName.Substring($extractedAddon.Length + 1)
        Assert ((Get-FileHash -LiteralPath $file.FullName).Hash -eq (Get-FileHash -LiteralPath (Join-Path $candidate $relativePath)).Hash) "ZIP differs from the finalized test file: $relativePath"
    }
    $zipReview = Get-Content -LiteralPath (Join-Path $extractedAddon "ReleaseReview.md") -Raw
    Assert ($zipReview -match '(?m)^Status: \[Approved for Release\]\s*$') "Final report did not approve the verified package."
    Assert ($zipReview -match '(?m)^- None\.\s*$') "Final report retained pending items after package verification."
    Assert ($zipReview -notmatch '(?m)^\| .+ \| PENDING(?:\s|:|$)') "Final report retained a pending check after package verification."
    $currentReview = Get-Content -LiteralPath $reviewPath -Raw
    Assert ($currentReview -match '(?m)^Status: \[Approved for Release\]\s*$') "Current release review was not updated after finalization."
    Assert ($currentReview -match '(?m)^- None\.\s*$') "Current release review still has pending items after finalization."
    Assert ($currentReview -eq $zipReview) "Current release review differs from the review inside the ZIP."
    Assert ($zipReview -match '(?m)^### Test results\s*$') "Final report lost the existing Test results section."
    Assert ($zipReview -notmatch '(?m)^## User testing\s*$') "Finalization added an extra report section."
    Assert ($zipReview -match 'Synthetic fixture confirmed the expected behavior') "Final report omitted the UAT result."
    Assert (-not (Test-Path -LiteralPath (Join-Path $extractedAddon "UserManual.bbcode"))) "ZIP included the obsolete manual."
    Assert (-not (Test-Path -LiteralPath (Join-Path $extractedAddon "tracked-items-editor.svg"))) "ZIP included a manual schematic."

    & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Cancel | Out-Null
    Assert (-not (Test-Path -LiteralPath $candidate)) "Cancellation left the managed test installation."
    Assert (Test-Path -LiteralPath $zip) "Cancellation removed the verified release ZIP."

    $hotfixVersion = [regex]::Match((Get-Content -LiteralPath $manifest -Raw), '(?m)^## Version: ([^\r\n]+)').Groups[1].Value
    $hotfixEvidence = Join-Path $devRoot "Project\Tests\Evidence\hotfix-diagnostic.txt"
    $null = New-Item -ItemType Directory -Path (Split-Path $hotfixEvidence -Parent) -Force
    Set-Content -LiteralPath $hotfixEvidence -Value "Synthetic DEV diagnostic evidence." -Encoding UTF8
    $waiverTemplate = Get-Content -LiteralPath (Join-Path $masRoot "Processes\Templates\HotfixReleaseWaiver.md") -Raw
    $hotfixRuntimeFiles = @((Get-Content -LiteralPath $manifest | ForEach-Object { $_.Trim().Replace('/', '\') }) |
        Where-Object { $_ -and -not $_.StartsWith("#") -and -not $_.StartsWith("--") })
    $hotfixRuntimeRecords = @(foreach ($relativePath in $hotfixRuntimeFiles) {
        [pscustomobject]@{
            Path = $relativePath
            Hash = (Get-FileHash -LiteralPath (Join-Path $devRoot $relativePath) -Algorithm SHA256).Hash
        }
    })
    $hotfixRuntimeIdentity = Get-HotfixRuntimeIdentity $hotfixRuntimeRecords $hotfixRuntimeFiles $profile
    $waiver = $waiverTemplate.
        Replace("<YYYY-MM-DDTHH:mm:ssZ>", "2000-01-01T00:00:00Z").
        Replace("<agreed major.minor.patch version>", $hotfixVersion).
        Replace("<brief user-facing reason and why this is a hotfix>", "Synthetic hotfix fixes a narrow HUD layout defect.").
        Replace("<DEV commit and any uncommitted source changes>", "synthetic-source").
        Replace("<x>/<y> passed", "1/1 passed").
        Replace("<release version>", $hotfixVersion).
        Replace("<repository path to retained diagnostic output>", "Project\Tests\Evidence\hotfix-diagnostic.txt").
        Replace("<SHA256 of the DEV runtime files used for UAT>", $hotfixRuntimeIdentity).
        Replace("<actual user-reported result from DEV testing>", "The user confirms DEV testing was fine with no issues.")
    Set-Content -LiteralPath $reviewPath -Value $waiver -Encoding UTF8
    foreach ($placeholderCase in @(
        @{ Content = $waiver.Replace("Synthetic hotfix fixes a narrow HUD layout defect.", "<brief user-facing reason and why this is a hotfix>"); Message = "identify 'Hotfix reason'" }
        @{ Content = $waiver.Replace("synthetic-source", "<DEV commit and any uncommitted source changes>"); Message = "identify 'Source identity'" }
    )) {
        Set-Content -LiteralPath $reviewPath -Value $placeholderCase.Content -Encoding UTF8
        Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } $placeholderCase.Message
        Assert (-not (Test-Path -LiteralPath $candidate)) "An incomplete hotfix waiver created a candidate."
    }
    Set-Content -LiteralPath $reviewPath -Value $waiver -Encoding UTF8
    $wrongUatIdentity = $waiver.Replace($hotfixRuntimeIdentity, ("0" * 64))
    Set-Content -LiteralPath $reviewPath -Value $wrongUatIdentity -Encoding UTF8
    Assert-Fails { & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage } "UAT runtime identity does not match"
    Assert (-not (Test-Path -LiteralPath $candidate)) "A mismatched DEV UAT identity created a candidate."
    Set-Content -LiteralPath $reviewPath -Value $waiver -Encoding UTF8
    $hotfixStageOutput = @(& $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Stage)
    Assert (($hotfixStageOutput -join "`n") -match "Hotfix waiver accepted") "Stage did not identify the hotfix waiver path."
    $hotfixState = Get-Content -LiteralPath ($statePath) -Raw | ConvertFrom-Json
    Assert ($hotfixState.ReleaseMode -eq "Hotfix") "Staging did not retain the hotfix release mode."
    $nextHotfixPatch = "{0}.{1}.{2}" -f [int]$hotfixVersion.Split('.')[0], [int]$hotfixVersion.Split('.')[1], (1 + [int]$hotfixVersion.Split('.')[2])
    Assert ((Get-Content -LiteralPath $manifest -Raw) -match "(?m)^## Version: $([regex]::Escape($nextHotfixPatch))\s*$") "Hotfix Stage did not advance DEV version."
    $hotfixCandidateHash = Get-CandidateIdentity
    $stagedWaiver = Get-Content -LiteralPath $reviewPath -Raw
    Assert ($stagedWaiver -match "(?m)^Candidate SHA256: $hotfixCandidateHash\s*$") "Hotfix waiver did not receive the staged candidate hash."
    $hotfixFinalizeOutput = @(& $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Finalize)
    Assert ($hotfixFinalizeOutput -contains "Hotfix waiver: full standards review skipped; package checks passed.") "Finalization did not keep the hotfix waiver distinct from a review."
    $hotfixZip = Join-Path $currentRelease "InventoryCompanion-v$hotfixVersion.zip"
    $hotfixArchive = Join-Path $publishRoot "Archive\InventoryCompanion-v$hotfixVersion.zip"
    Assert ((Get-FileHash -LiteralPath $hotfixZip).Hash -eq (Get-FileHash -LiteralPath $hotfixArchive).Hash) "Hotfix ZIP and retained archive hashes differ."
    $hotfixReport = Get-Content -LiteralPath $reviewPath -Raw
    Assert ($hotfixReport -match '(?m)^Status: \[Hotfix Waiver - Package Verified\]\s*$') "Finalization did not mark the hotfix package verified."
    Assert ($hotfixReport -match '(?m)^Full standards review: SKIPPED\s*$') "Finalization disguised the skipped standards review."
    Assert ($hotfixReport -match '(?m)^Package verification: PASS') "Finalization did not record package verification."
    $publishScript = Join-Path $toolsRoot "Publish-ESOUI.ps1"
    $publicationOutput = @(& $publishScript -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Publish -Id 4997 -Compatible "1.2.3" -WhatIf)
    Assert (($publicationOutput -join "`n") -match "Package:") "Hotfix publication verification did not reach the no-upload approval boundary."
    $originalZipBytes = [System.IO.File]::ReadAllBytes($hotfixArchive)
    $archive = [System.IO.Compression.ZipFile]::Open($hotfixArchive, [System.IO.Compression.ZipArchiveMode]::Update)
    try {
        $entry = $archive.GetEntry("InventoryCompanion/Core/LoadCheck.lua")
        $entry.Delete()
        $entry = $archive.CreateEntry("InventoryCompanion/Core/LoadCheck.lua")
        $writer = [System.IO.StreamWriter]::new($entry.Open())
        try { $writer.Write("-- tampered runtime") } finally { $writer.Dispose() }
    } finally { $archive.Dispose() }
    Copy-Item -LiteralPath $hotfixArchive -Destination $hotfixZip -Force
    Assert-Fails { & $publishScript -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Publish -Id 4997 -Compatible "1.2.3" -WhatIf } "differs from its frozen candidate record"
    [System.IO.File]::WriteAllBytes($hotfixArchive, $originalZipBytes)
    [System.IO.File]::WriteAllBytes($hotfixZip, $originalZipBytes)
    $archive = [System.IO.Compression.ZipFile]::Open($hotfixArchive, [System.IO.Compression.ZipArchiveMode]::Update)
    try { $null = $archive.CreateEntry("InventoryCompanion/Core/Init.lua") } finally { $archive.Dispose() }
    Copy-Item -LiteralPath $hotfixArchive -Destination $hotfixZip -Force
    Assert-Fails { & $publishScript -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Publish -Id 4997 -Compatible "1.2.3" -WhatIf } "exactly one runtime entry"
    [System.IO.File]::WriteAllBytes($hotfixArchive, $originalZipBytes)
    [System.IO.File]::WriteAllBytes($hotfixZip, $originalZipBytes)
    & $script -Addon InventoryCompanion -ProfileRoot $profileRoot -Action Cancel | Out-Null
    Assert (-not (Test-Path -LiteralPath $candidate)) "Hotfix cancellation left the managed test installation."

    $unrelatedTarget = Join-Path $masRoot 'AddOns\Unrelated\Publish\sentinel.txt'
    Assert ((Get-Content -LiteralPath $unrelatedTarget -Raw).Trim() -eq 'unrelated fixture target' -and
        (Get-FileHash -LiteralPath $unrelatedTarget -Algorithm SHA256).Hash -eq $unrelatedTargetHash) "Package actions changed an unrelated target."
    Write-Output "PackageRelease regression tests passed: $passed assertions."
} finally {
    if (Test-Path -LiteralPath $fixtureRoot) {
        Remove-Item -LiteralPath $fixtureRoot -Recurse -Force
    }
}

