#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'AddonProfile.ps1')
$script:assertions = 0
function Assert([bool]$condition, [string]$message) {
    if (!$condition) {
        throw "ASSERTION FAILED: $message"
    }
    $script:assertions++
}
function ExpectFail([scriptblock]$action, [string]$message) {
    try {
        & $action | Out-Null
    }
    catch {
        Assert ($_.Exception.Message.Contains($message)) "Expected '$message', got '$($_.Exception.Message)'"
        return
    }
    throw "Expected failure containing '$message'."
}
function Invoke-TestGit([string]$root, [string[]]$gitArgs) {
    $out = @(& git -C $root @gitArgs 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "git test command failed: $($out -join ' ')"
    }
    return ($out -join "`n").Trim()
}
function Commit([string]$root, [string]$message) {
    Invoke-TestGit $root @('add', '-A') | Out-Null
    Invoke-TestGit $root @('commit', '-m', $message) | Out-Null
}
function NewFixture([switch]$DevLeaf) {
    $base = Join-Path ([IO.Path]::GetTempPath()) ('package-test-' + [guid]::NewGuid().ToString('N'))
    $mas = Join-Path $base 'MAS'
    $tools = Join-Path $mas 'Release Tools'
    $profiles = Join-Path $mas 'Release Profiles'
    $leaf = if ($DevLeaf) {
        'InventoryCompanion_DEV'
    }
    else {
        'InventoryCompanion'
    }
    $checkout = Join-Path (Join-Path $base 'live\AddOns') $leaf
    $null = New-Item -ItemType Directory -Path $tools, $profiles, $checkout -Force
    foreach ($file in @('AddonProfile.ps1', 'ReleaseWaiver.ps1', 'PackageRelease.ps1', 'Check-EsouiRules.py')) {
        Copy-Item (Join-Path $PSScriptRoot $file) (Join-Path $tools $file)
    }
    $profileContents = @"
@{
    SchemaVersion = 2
    Name = 'InventoryCompanion'
    CheckoutPath = '$checkout'
    ManifestFileName = 'InventoryCompanion.txt'
    InitPath = 'Core\Init.lua'
    ManifestIdentity = @{
        Title = 'InventoryCompanion'
        SavedVariables = @('InventoryCompanion_SavedVariables', 'InventoryCompanion_Diagnostics')
    }
    RuntimeIdentity = @{
        Name = 'InventoryCompanion'
        SettingsName = 'InventoryCompanion_SavedVariables'
    }
    DiagnosticsSavedVariable = 'InventoryCompanion_Diagnostics'
    MasAddonFolder = 'AddOns\InventoryCompanion'
    ESOUI = @{
        Supported = `$true
        AddonId = 4997
    }
    OfflineTestEntryPoint = 'AddOns\InventoryCompanion\Tests\Run-RuleTests.py'
    Capabilities = @{
        PackageRelease = `$true
        Publish = `$true
    }
    Unsupported = @{
        PackageRelease = ''
        Publish = ''
        OfflineTestEntryPoint = ''
    }
}
"@
    [IO.File]::WriteAllText((Join-Path $profiles 'InventoryCompanion.psd1'), $profileContents, [Text.UTF8Encoding]::new($false))
    $manifestLines = @(
        '; ESO manifest comment'
        '  ; Indented ESO manifest comment'
        '# Existing hash comment'
        '-- Existing Lua-style comment'
        '## Title: InventoryCompanion'
        '## SavedVariables: InventoryCompanion_SavedVariables InventoryCompanion_Diagnostics'
        '## Version: 1.2.3'
        '## AddOnVersion: 10203'
        'Core/Init.lua'
        'Core/Support.lua'
    )
    $manifest = ($manifestLines -join "`r`n") + "`r`n"
    [IO.File]::WriteAllText((Join-Path $checkout 'InventoryCompanion.txt'), $manifest, [Text.UTF8Encoding]::new($false))
    $core = Join-Path $checkout 'Core'
    $null = New-Item -ItemType Directory -Path $core
    $initLines = @(
        'InventoryCompanion = {'
        '    Name = "InventoryCompanion",'
        '    SettingsName = "InventoryCompanion_SavedVariables",'
        '    Version = "1.2.3",'
        '}'
    )
    $init = ($initLines -join "`r`n") + "`r`n"
    [IO.File]::WriteAllText((Join-Path $core 'Init.lua'), $init, [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $core 'Support.lua'), 'return true', [Text.UTF8Encoding]::new($false))
    $source = Join-Path $checkout 'Project\Publishing\Source Documents'
    $null = New-Item -ItemType Directory -Path $source -Force
    [IO.File]::WriteAllText((Join-Path $source 'ReadMe-Header.bbcode'), 'Header', [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $source 'ReadMe-Body.bbcode'), 'Body', [Text.UTF8Encoding]::new($false))
    $change = '[SIZE="4"][B]Synthetic Changelog[/B][/SIZE]' + "`r`n`r`n" + '[SIZE="2"][B]1.2.3[/B][/SIZE]' + "`r`n`r`n[LIST]`r`n[/LIST]`r`n"
    [IO.File]::WriteAllText((Join-Path $source 'Changelog.bbcode'), $change, [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $checkout 'ReadMe.bbcode'), '[b]Synthetic description[/b]', [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $checkout 'Changelog.bbcode'), $change, [Text.UTF8Encoding]::new($false))
    $addonProfile = Get-AddonProfile -Name InventoryCompanion -ProfileRoot $profiles
    $identity = Get-RuntimeIdentity $addonProfile
    $review = @"
# Synthetic Release Review
Status: [Not Approved]
Reviewed (UTC): 2026-12-15T00:00:00Z
Reviewer: Synthetic reviewer
Add-on: InventoryCompanion
Reviewed source: synthetic release source
Baseline review: NONE
Review mode: FULL
Release version: 1.2.3
Release commit: <filled at freeze>
Review status: COMPLETE - no findings

### Checks performed and results
| Check | Changed | Result |
|---|---|---|
| **Package and installation:** Confirm the intended top-level add-on folder(s). | Yes | PENDING: archive contents |
| **Package and installation:** Exclude executables unless a documented ESOUI exception permits them. | Yes | PENDING: (exclusions) |
| **Package and installation:** Required upload files are the ReadMe, Changelog, and ZIP file. | Yes | PENDING: (required upload files) |

### Test results
- 5/5 synthetic tests passed
- 2/2 user driven unit tests passed
- UAT: PASS; runtime identity: $identity; synthetic observations recorded.

### Summary
Synthetic standards review completed.

### Findings
- No findings identified in the assessed scope.

### Pending items
- Package and installation (runtime files and archive contents)
- Package and installation (exclusions)
- Package and installation (required upload files)

### Documentation review
| Document | Check | Result |
|---|---|---|
| `Project/Publishing/Source Documents/ReadMe-Header.bbcode` | Listing | PASS: synthetic |
| `Project/Publishing/Source Documents/ReadMe-Body.bbcode` | Overview | PASS: synthetic |
| `Project/Publishing/Source Documents/Changelog.bbcode` | Changes | PASS: synthetic |

### Version recommendation
Recommend 1.2.3 for this synthetic fixture.

### Changes reviewed
- Core/Init.lua and Core/Support.lua.
"@
    [IO.File]::WriteAllText((Join-Path $checkout 'ReleaseReview.md'), $review, [Text.UTF8Encoding]::new($false))
    $templates = Join-Path $mas 'Processes\Templates'
    $game = Join-Path $base 'game'
    $null = New-Item -ItemType Directory -Path $templates, (Join-Path $game 'esoui\libraries') -Force
    [IO.File]::WriteAllText((Join-Path $templates 'ReleaseReview.md'), $review, [Text.UTF8Encoding]::new($false))
    $gameNames = "h2. Global Variables`n* BAG_BACKPACK`nh2. Game API`n* GetItemId()`nh2. Object API`nh2. UI XML Layout`n* alpha *number*`n"
    [IO.File]::WriteAllText((Join-Path $game 'ESOUIDocumentation.txt'), $gameNames, [Text.UTF8Encoding]::new($false))
    Invoke-TestGit $checkout @('init') | Out-Null
    Invoke-TestGit $checkout @('config', 'core.autocrlf', 'false') | Out-Null
    Invoke-TestGit $checkout @('config', 'user.name', 'Synthetic Author') | Out-Null
    Invoke-TestGit $checkout @('config', 'user.email', 'synthetic@example.invalid') | Out-Null
    Commit $checkout 'Initial release source'
    return [pscustomobject]@{
        Root        =$base
        Mas         =$mas
        Tool        =(Join-Path $tools 'PackageRelease.ps1')
        ProfileRoot =$profiles
        Checkout    =$checkout
        Review      =Join-Path $checkout 'ReleaseReview.md'
        Game        =$game
        Profile     =$addonProfile
    }
}
function Run([object]$fixture, [string]$action) {
    & $fixture.Tool -Addon InventoryCompanion -ProfileRoot $fixture.ProfileRoot -Action $action -GameSource $fixture.Game
}
function Cleanup([object]$fixture) {
    if (Test-Path -LiteralPath $fixture.Root) {
        Remove-Item -LiteralPath $fixture.Root -Recurse -Force
    }
}
$fixtures = [Collections.Generic.List[object]]::new()
try {
    $fixture = NewFixture
    $fixtures.Add($fixture)
    $validProfile = Get-AddonProfile -Name InventoryCompanion -ProfileRoot $fixture.ProfileRoot
    Assert ($validProfile.SchemaVersion -eq 2) 'Valid v2 profile was rejected.'
    $profilePath = Join-Path $fixture.ProfileRoot 'InventoryCompanion.psd1'
    $profileText = [IO.File]::ReadAllText($profilePath)
    $unknownFieldProfile = $profileText.Replace(
        'SchemaVersion = 2',
        "SchemaVersion = 2`r`n    Unexpected = 'x'"
    )
    [IO.File]::WriteAllText($profilePath, $unknownFieldProfile, [Text.UTF8Encoding]::new($false))
    ExpectFail {
        Get-AddonProfile -Name InventoryCompanion -ProfileRoot $fixture.ProfileRoot
    } 'unsupported or ambiguous'
    [IO.File]::WriteAllText($profilePath, $profileText, [Text.UTF8Encoding]::new($false))
    $missingInitPathProfile = [regex]::Replace(
        $profileText,
        "(?m)^    InitPath = 'Core\\Init\.lua'\r?\n",
        ''
    )
    [IO.File]::WriteAllText($profilePath, $missingInitPathProfile, [Text.UTF8Encoding]::new($false))
    ExpectFail {
        Get-AddonProfile -Name InventoryCompanion -ProfileRoot $fixture.ProfileRoot
    } 'missing required field'
    [IO.File]::WriteAllText($profilePath, $profileText, [Text.UTF8Encoding]::new($false))
    $invalidDiagnosticsProfile = $profileText.Replace(
        "'InventoryCompanion_SavedVariables', 'InventoryCompanion_Diagnostics'",
        "'InventoryCompanion_SavedVariables', 'Other_Diagnostics'"
    )
    [IO.File]::WriteAllText($profilePath, $invalidDiagnosticsProfile, [Text.UTF8Encoding]::new($false))
    ExpectFail {
        Get-AddonProfile -Name InventoryCompanion -ProfileRoot $fixture.ProfileRoot
    } 'DiagnosticsSavedVariable'
    [IO.File]::WriteAllText($profilePath, $profileText, [Text.UTF8Encoding]::new($false))
    $wrongSettingsProfile = $profileText.Replace(
        "SettingsName = 'InventoryCompanion_SavedVariables'",
        "SettingsName = 'InventoryCompanion_Wrong'"
    )
    [IO.File]::WriteAllText($profilePath, $wrongSettingsProfile, [Text.UTF8Encoding]::new($false))
    ExpectFail {
        Get-AddonProfile -Name InventoryCompanion -ProfileRoot $fixture.ProfileRoot
    } 'must be the first'
    [IO.File]::WriteAllText($profilePath, $profileText, [Text.UTF8Encoding]::new($false))
    $live = Join-Path $fixture.Root 'live'
    $svdir = Join-Path $live 'SavedVariables'
    $null = New-Item -ItemType Directory -Path $svdir -Force
    $sv = Join-Path $svdir 'InventoryCompanion.lua'
    [IO.File]::WriteAllText($sv, 'synthetic saved variables', [Text.UTF8Encoding]::new($false))
    $backup = @(Run $fixture 'Backup')
    $backupFile = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Saved Variable Backups'
    $savedBackup = Get-ChildItem $backupFile -File | Select-Object -First 1
    $sourceHash = (Get-FileHash $sv -Algorithm SHA256).Hash
    $backupHash = (Get-FileHash $savedBackup.FullName -Algorithm SHA256).Hash
    Assert ($null -ne $savedBackup -and $sourceHash -eq $backupHash) 'Backup must be copied and hash-verified.'
    $identityOutput = @(Run $fixture 'RuntimeIdentity')
    Assert (($identityOutput -join '') -match 'Runtime identity: [A-F0-9]{64}') 'RuntimeIdentity did not print hash.'

    $otherCheckout = Join-Path $fixture.Root 'live\AddOns\OtherAddon'
    $otherCore = Join-Path $otherCheckout 'Core'
    $null = New-Item -ItemType Directory -Path $otherCore -Force
    $otherProfilePath = Join-Path $fixture.ProfileRoot 'OtherAddon.psd1'
    $otherProfileText = $profileText.Replace('InventoryCompanion', 'OtherAddon')
    [IO.File]::WriteAllText($otherProfilePath, $otherProfileText, [Text.UTF8Encoding]::new($false))
    $otherManifest = @(
        '## Title: OtherAddon'
        '## SavedVariables: OtherAddon_SavedVariables OtherAddon_Diagnostics'
        '## Version: 1.2.3'
        '## AddOnVersion: 10203'
        'Core/Init.lua'
    ) -join "`r`n"
    [IO.File]::WriteAllText((Join-Path $otherCheckout 'OtherAddon.txt'), $otherManifest, [Text.UTF8Encoding]::new($false))
    $otherInit = @(
        '    Name = "OtherAddon",'
        '    SettingsName = "OtherAddon_SavedVariables",'
        '    Version = "1.2.3",'
    ) -join "`r`n"
    [IO.File]::WriteAllText((Join-Path $otherCore 'Init.lua'), $otherInit, [Text.UTF8Encoding]::new($false))
    Invoke-TestGit $otherCheckout @('init') | Out-Null
    Invoke-TestGit $otherCheckout @('config', 'core.autocrlf', 'false') | Out-Null
    Invoke-TestGit $otherCheckout @('config', 'user.name', 'Synthetic Author') | Out-Null
    Invoke-TestGit $otherCheckout @('config', 'user.email', 'synthetic@example.invalid') | Out-Null
    Commit $otherCheckout 'Initial other addon source'
    $otherSavedVariables = Join-Path $svdir 'OtherAddon.lua'
    [IO.File]::WriteAllText($otherSavedVariables, 'other synthetic saved variables', [Text.UTF8Encoding]::new($false))
    & $fixture.Tool -Addon OtherAddon -ProfileRoot $fixture.ProfileRoot -Action Backup | Out-Null
    $otherBackupDir = Join-Path $fixture.Mas 'AddOns\OtherAddon\Saved Variable Backups'
    $otherBackup = Get-ChildItem $otherBackupDir -File | Select-Object -First 1
    Assert ($null -ne $otherBackup -and
        (Get-FileHash $otherBackup.FullName -Algorithm SHA256).Hash -eq
        (Get-FileHash $otherSavedVariables -Algorithm SHA256).Hash) 'Other addon backup is missing or incorrect.'
    $otherIdentityOutput = @(& $fixture.Tool -Addon OtherAddon -ProfileRoot $fixture.ProfileRoot -Action RuntimeIdentity)
    Assert (($otherIdentityOutput -join '') -match 'Runtime identity: [A-F0-9]{64}' -and
        ($otherIdentityOutput -join '') -cne ($identityOutput -join '')) 'Other addon must have its own runtime identity.'
    [IO.File]::WriteAllText($otherProfilePath, $otherProfileText.Replace(
        "SettingsName = 'OtherAddon_SavedVariables'", "SettingsName = 'OtherAddon_Wrong'"
    ), [Text.UTF8Encoding]::new($false))
    ExpectFail {
        & $fixture.Tool -Addon OtherAddon -ProfileRoot $fixture.ProfileRoot -Action Backup
    } 'must be the first'
    Assert ((Get-FileHash $savedBackup.FullName -Algorithm SHA256).Hash -eq $backupHash -and
        (Get-FileHash $sv -Algorithm SHA256).Hash -eq $sourceHash) 'Invalid other addon profile changed the first addon data.'

    [IO.File]::AppendAllText((Join-Path $fixture.Checkout 'Core\Support.lua'), "`n-- changed`n")
    ExpectFail {
        Run $fixture 'RuntimeIdentity'
    } 'uncommitted or untracked changes'
    Invoke-TestGit $fixture.Checkout @('checkout', '--', 'Core/Support.lua') | Out-Null
    $manifestPath = Join-Path $fixture.Checkout 'InventoryCompanion.txt'
    [IO.File]::AppendAllText($manifestPath, "Core/./Support.lua`r`n")
    ExpectFail {
        Get-RuntimeIdentity $fixture.Profile
    } 'Duplicate manifest entry'
    Invoke-TestGit $fixture.Checkout @('checkout', '--', 'InventoryCompanion.txt') | Out-Null
}
finally {
    foreach ($fixtureToClean in $fixtures) {
        Cleanup $fixtureToClean
    }
    $fixtures.Clear()
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $null = New-Item -ItemType File -Path (Join-Path $fixture.Checkout 'untracked.txt')
    ExpectFail {
        Run $fixture 'Freeze'
    } 'clean working tree'
    Remove-Item (Join-Path $fixture.Checkout 'untracked.txt')
    $output = @(Run $fixture 'Freeze')
    $current = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish\Current release'
    $statePath = Join-Path $current 'freeze.json'
    $state = Get-Content $statePath -Raw | ConvertFrom-Json
    $zip = Join-Path $current $state.ArchiveName
    $archiveHash = (Get-FileHash $zip -Algorithm SHA256).Hash
    $hasValidState = $state.Schema -eq 2 -and $state.ReviewedCommit -ne $state.FreezeCommit
    Assert ($hasValidState -and $state.ArchiveSha256 -eq $archiveHash) 'freeze.json metadata is incorrect.'
    $hasRuntimeIdentity = $state.RuntimeIdentity -match '^[A-F0-9]{64}$'
    Assert ($hasRuntimeIdentity -and $state.Records.Count -eq 6) 'freeze.json must record runtime identity and exact files.'
    $review = [IO.File]::ReadAllText($fixture.Review)
    $hasApprovedStatus = $review -match '(?m)^Status: \[Approved for Release\]\s*$'
    $hasReviewedCommit = $review -match "(?m)^Release commit: $([regex]::Escape($state.ReviewedCommit))\s*$"
    $hasNoPendingItems = $review -match '(?m)^- None\.\s*$'
    $hasFinalVerificationSummary = $review.Contains('Final package verification passed.')
    $reviewIsComplete = $hasApprovedStatus -and $hasReviewedCommit -and
        $hasNoPendingItems -and $hasFinalVerificationSummary
    Assert $reviewIsComplete 'Freeze did not complete review.'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        $actual = @($archive.Entries | ForEach-Object FullName)
    }
    finally {
        $archive.Dispose()
    }
    $expected = @($state.Records | ForEach-Object {
            "InventoryCompanion/$($_.Path)"
        })
    $zipEntriesMatch = @(Compare-Object ($actual | Sort-Object) ($expected | Sort-Object)).Count -eq 0
    Assert $zipEntriesMatch 'ZIP entries differ from Records or top folder.'
}
finally {
    Cleanup $fixture
    $fixtures.Clear()
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $license = Join-Path $fixture.Checkout 'LICENSE'
    [IO.File]::WriteAllText($license, 'Synthetic license notice', [Text.UTF8Encoding]::new($false))
    Commit $fixture.Checkout 'Add license notice'
    Run $fixture 'Freeze' | Out-Null
    $current = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish\Current release'
    $state = Get-Content (Join-Path $current 'freeze.json') -Raw | ConvertFrom-Json
    $record = @($state.Records | Where-Object Path -CEQ 'LICENSE')
    Assert ($record.Count -eq 1 -and $record[0].Hash -ceq (Get-FileHash -LiteralPath $license -Algorithm SHA256).Hash) 'Freeze must record the license notice.'
    $archive = [IO.Compression.ZipFile]::OpenRead((Join-Path $current $state.ArchiveName))
    try {
        $entry = $archive.GetEntry('InventoryCompanion/LICENSE')
        Assert ($null -ne $entry) 'Freeze must include the license notice in the ZIP.'
        $reader = [IO.StreamReader]::new($entry.Open())
        try {
            Assert ($reader.ReadToEnd() -ceq 'Synthetic license notice') 'ZIP license notice differs from the checkout.'
        }
        finally {
            $reader.Dispose()
        }
    }
    finally {
        $archive.Dispose()
    }
}
finally {
    Cleanup $fixture
    $fixtures.Clear()
}
function RefreshUat([object]$fixture) {
    $addonProfile = Get-AddonProfile -Name InventoryCompanion -ProfileRoot $fixture.ProfileRoot
    $id = Get-RuntimeIdentity $addonProfile
    $reviewContent = [IO.File]::ReadAllText($fixture.Review)
    $uatPattern = '(?m)^- UAT: PASS; runtime identity: [A-Fa-f0-9]{64};'
    $updatedUatLine = "- UAT: PASS; runtime identity: $id;"
    $reviewContent = [regex]::Replace($reviewContent, $uatPattern, $updatedUatLine)
    [IO.File]::WriteAllText($fixture.Review, $reviewContent, [Text.UTF8Encoding]::new($false))
}
function ChangeCommit([object]$fixture, [string]$path, [string]$old, [string]$new, [string]$message) {
    $full = Join-Path $fixture.Checkout $path
    $text = [IO.File]::ReadAllText($full)
    if (!$text.Contains($old)) {
        throw "Fixture token not found: $old"
    }
    [IO.File]::WriteAllText($full, $text.Replace($old, $new), [Text.UTF8Encoding]::new($false))
    Commit $fixture.Checkout $message
}
# Naming and metadata refusals are assessed separately so each validation boundary is reached.
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    Run $fixture 'Freeze' | Out-Null
    $current = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish\Current release'
    $statePath = Join-Path $current 'freeze.json'
    $state = Get-Content $statePath -Raw | ConvertFrom-Json
    $state.ArchiveName = '..\outside.zip'
    $state | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $statePath -Encoding utf8
    ExpectFail {
        Run $fixture 'Discard'
    } 'invalid or incomplete metadata'
    Assert (Test-Path (Join-Path $current 'InventoryCompanion-v1.2.3.zip')) 'Discard used an unsafe archive path from freeze.json.'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $manifest = Join-Path $fixture.Checkout 'InventoryCompanion.txt'
    [IO.File]::AppendAllText($manifest, "Core/./Support.lua`r`n")
    Commit $fixture.Checkout 'duplicate normalized manifest path' | Out-Null
    ExpectFail {
        Run $fixture 'Freeze'
    } 'Duplicate manifest entry'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $fixture = NewFixture -DevLeaf
    $fixtures.Add($fixture)
    ExpectFail {
        Run $fixture 'Freeze'
    } 'release-named checkout'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $pfile = Join-Path $fixture.ProfileRoot 'InventoryCompanion.psd1'
    $ptext = [IO.File]::ReadAllText($pfile)
    $ptext = $ptext.Replace(
        "ManifestFileName = 'InventoryCompanion.txt'",
        "ManifestFileName = 'InventoryCompanion_DEV.txt'"
    )
    $sourceManifestPath = Join-Path $fixture.Checkout 'InventoryCompanion.txt'
    $devManifestPath = Join-Path $fixture.Checkout 'InventoryCompanion_DEV.txt'
    $sourceManifestText = [IO.File]::ReadAllText($sourceManifestPath)
    [IO.File]::WriteAllText($devManifestPath, $sourceManifestText, [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText($pfile, $ptext, [Text.UTF8Encoding]::new($false))
    Commit $fixture.Checkout 'changed manifest name' | Out-Null
    ExpectFail {
        Run $fixture 'Freeze'
    } 'release-named checkout'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $profilePath = Join-Path $fixture.ProfileRoot 'InventoryCompanion.psd1'
    $settingsLine = "SettingsName = 'InventoryCompanion_SavedVariables'"
    $bothTables = "'InventoryCompanion_SavedVariables', 'InventoryCompanion_Diagnostics'"
    $profileText = [IO.File]::ReadAllText($profilePath)
    $noSettingsProfile = $profileText.Replace($settingsLine, 'SettingsName = $null').Replace($bothTables, "'InventoryCompanion_Diagnostics'")
    foreach ($case in @(@{
                Text  = $profileText.Replace($settingsLine, 'SettingsName = $null')
                Error = 'must list only its diagnostics table'
            }, @{
                Text  = $noSettingsProfile.Replace('SettingsName = $null', "SettingsName = ''")
                Error = 'invalid RuntimeIdentity.SettingsName'
            }, @{
                Text  = $noSettingsProfile.Replace('SettingsName = $null', '')
                Error = 'missing required field'
            }, @{
                Text  = $noSettingsProfile.Replace('SettingsName = $null', "SettingsName = 'InventoryCompanion_Diagnostics'")
                Error = 'invalid ManifestIdentity.SavedVariables'
            }, @{
                Text  = $noSettingsProfile.Replace("DiagnosticsSavedVariable = 'InventoryCompanion_Diagnostics'", "DiagnosticsSavedVariable = 'Other_Diagnostics'")
                Error = 'DiagnosticsSavedVariable'
            })) {
        [IO.File]::WriteAllText($profilePath, $case.Text, [Text.UTF8Encoding]::new($false))
        ExpectFail {
            Get-AddonProfile -Name InventoryCompanion -ProfileRoot $fixture.ProfileRoot
        } $case.Error
    }
    [IO.File]::WriteAllText($profilePath, $noSettingsProfile, [Text.UTF8Encoding]::new($false))
    $loadedProfile = Get-AddonProfile -Name InventoryCompanion -ProfileRoot $fixture.ProfileRoot
    Assert ($null -eq $loadedProfile.RuntimeIdentity.SettingsName) 'A profile without settings must load.'
    ExpectFail {
        Run $fixture 'Freeze'
    } 'Manifest Title or SavedVariables identity'
    ChangeCommit $fixture 'InventoryCompanion.txt' 'InventoryCompanion_SavedVariables InventoryCompanion_Diagnostics' 'InventoryCompanion_Diagnostics' 'only diagnostics' | Out-Null
    ExpectFail {
        Run $fixture 'Freeze'
    } 'must not assign SettingsName'
    ChangeCommit $fixture 'Core\Init.lua' "    SettingsName = `"InventoryCompanion_SavedVariables`",`r`n" '' 'no settings name' | Out-Null
    RefreshUat $fixture
    Commit $fixture.Checkout 'refresh UAT' | Out-Null
    Run $fixture 'Freeze' | Out-Null
    $current = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish\Current release'
    Assert (Test-Path (Join-Path $current 'InventoryCompanion-v1.2.3.zip')) 'An addon without settings must Freeze.'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
foreach ($case in @(@{
            Path    ='InventoryCompanion.txt'
            Old     ='## Title: InventoryCompanion'
            New     ='## Title: InventoryCompanion [DEV]'
            Message ='wrong title'
            Error   ='Manifest Title'
        }, @{
            Path    ='InventoryCompanion.txt'
            Old     ='InventoryCompanion_SavedVariables InventoryCompanion_Diagnostics'
            New     ='InventoryCompanion_SavedVariables_dev InventoryCompanion_Diagnostics'
            Message ='wrong saved variables'
            Error   ='Manifest Title'
        }, @{
            Path    ='Core\Init.lua'
            Old     ='    Name = "InventoryCompanion",'
            New     ='    Name = "InventoryCompanion_DEV",'
            Message ='wrong init name'
            Error   ='release identity assignment'
        }, @{
            Path    ='InventoryCompanion.txt'
            Old     ='## Version: 1.2.3'
            New     ='## Version: 1.2.4'
            Message ='wrong version'
            Error   ='AddOnVersion'
        })) {
    $fixture = NewFixture
    $fixtures.Add($fixture)
    try {
        ChangeCommit $fixture $case.Path $case.Old $case.New $case.Message | Out-Null
        ExpectFail {
            Run $fixture 'Freeze'
        } $case.Error
    }
    finally {
        Cleanup $fixture
        $fixtures.Remove($fixture)
    }
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    ChangeCommit $fixture 'ReleaseReview.md' 'Status: [Not Approved]' 'Status: [Approved to Test]' 'premature review status' | Out-Null
    ExpectFail {
        Run $fixture 'Freeze'
    } 'Status must be [Not Approved]'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $identity = Get-RuntimeIdentity $fixture.Profile
    $old = "runtime identity: $identity"
    $new = 'runtime identity: ' + ('0' * 64)
    ChangeCommit $fixture 'ReleaseReview.md' $old $new 'wrong UAT identity' | Out-Null
    ExpectFail {
        Run $fixture 'Freeze'
    } 'UAT runtime identity does not match'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    ChangeCommit $fixture 'Changelog.bbcode' 'Synthetic Changelog' 'Changed root changelog' 'diverged changelog' | Out-Null
    ExpectFail {
        Run $fixture 'Freeze'
    } 'byte-identical'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
foreach ($badPath in @('Core\Bad.ps1', '.private.lua')) {
    $fixture = NewFixture
    $fixtures.Add($fixture)
    try {
        $rel = if ($badPath.Contains('\')) {
            $badPath
        }
        else {
            'Core\' + $badPath
        }
        $manifest = Join-Path $fixture.Checkout 'InventoryCompanion.txt'
        [IO.File]::AppendAllText($manifest, "$($rel.Replace('\','/'))`r`n")
        $dest = Join-Path $fixture.Checkout $rel
        $null = New-Item -ItemType Directory -Path (Split-Path $dest -Parent) -Force
        [IO.File]::WriteAllText($dest, 'synthetic prohibited file', [Text.UTF8Encoding]::new($false))
        RefreshUat $fixture
        Commit $fixture.Checkout 'add prohibited package path' | Out-Null
        $expectedError = if ([IO.Path]::GetExtension($rel) -eq '.ps1') {
            'prohibited executable or script'
        }
        else {
            'hidden or version-control path'
        }
        ExpectFail {
            Run $fixture 'Freeze'
        } $expectedError
    }
    finally {
        Cleanup $fixture
        $fixtures.Remove($fixture)
    }
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $current = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish\Current release'
    $null = New-Item -ItemType Directory -Path $current -Force
    [IO.File]::WriteAllText((Join-Path $current 'InventoryCompanion-v1.2.3.zip'), 'existing', [Text.UTF8Encoding]::new($false))
    ExpectFail {
        Run $fixture 'Freeze'
    } 'Frozen ZIP already exists'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $publish = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish'
    $null = New-Item -ItemType Directory -Path $publish -Force
    $blockPath = Join-Path $publish 'Current release'
    [IO.File]::WriteAllText($blockPath, 'block destination', [Text.UTF8Encoding]::new($false))
    $before = Invoke-TestGit $fixture.Checkout @('rev-parse', 'HEAD')
    $reviewBytes = [IO.File]::ReadAllBytes($fixture.Review)
    ExpectFail {
        Run $fixture 'Freeze'
    } 'Could not find a part of the path'
    $headAfterFailure = Invoke-TestGit $fixture.Checkout @('rev-parse', 'HEAD')
    Assert ($headAfterFailure -ceq $before) 'Freeze failure after review write did not roll back its commit.'
    $restoredReviewBytes = [IO.File]::ReadAllBytes($fixture.Review)
    $reviewWasRestored = [Convert]::ToBase64String($restoredReviewBytes) -ceq
        [Convert]::ToBase64String($reviewBytes)
    Assert $reviewWasRestored 'Freeze failure did not restore original review bytes.'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $id = Get-RuntimeIdentity (Get-AddonProfile -Name InventoryCompanion -ProfileRoot $fixture.ProfileRoot)
    [IO.File]::WriteAllText((Join-Path $fixture.Checkout 'Evidence.txt'), 'synthetic diagnostic evidence', [Text.UTF8Encoding]::new($false))
    $waiver = @"
# Hotfix Release Waiver
Status: [Hotfix Waiver - Authorized]
Waiver authorized by: @Tim-P
Waiver authorized (UTC): 2026-12-15T00:00:00Z
Release version: 1.2.3
Hotfix reason: Synthetic hotfix test.
Source identity: Synthetic fixture source commit.
Full standards review: SKIPPED
Waiver scope: Skip the full release standards review for this hotfix only.
Release commit: <filled at freeze>
Focused synthetic tests: 3/3 passed
Diagnostic: 3/3 passed; runtime version=1.2.3
Diagnostic evidence: Evidence.txt
UAT runtime identity: $id
UAT report: The user reported the synthetic run passed.
Package verification: PENDING (Freeze has not run)
Publication approval: NOT GRANTED
"@
    [IO.File]::WriteAllText($fixture.Review, $waiver, [Text.UTF8Encoding]::new($false))
    Commit $fixture.Checkout 'prepare hotfix waiver' | Out-Null
    Run $fixture 'Freeze' | Out-Null
    $state = Get-Content (Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish\Current release\freeze.json') -Raw | ConvertFrom-Json
    $result = [IO.File]::ReadAllText($fixture.Review)
    $hasHotfixMode = $state.ReleaseMode -eq 'Hotfix'
    $hasVerifiedWaiverStatus = $result -match '(?m)^Status: \[Hotfix Waiver - Package Verified\]\s*$'
    $hasPackageVerification = $result -match '(?m)^Package verification: PASS — Freeze verified the package\.\s*$'
    $hasWaiverCommit = $result -match "(?m)^Release commit: $([regex]::Escape($state.ReviewedCommit))\s*$"
    $waiverIsComplete = $hasHotfixMode -and $hasVerifiedWaiverStatus -and
        $hasPackageVerification -and $hasWaiverCommit
    Assert $waiverIsComplete 'Hotfix Freeze did not complete waiver correctly.'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $original = [IO.File]::ReadAllBytes($fixture.Review)
    Run $fixture 'Freeze' | Out-Null
    $current = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish\Current release'
    $state = Get-Content (Join-Path $current 'freeze.json') -Raw | ConvertFrom-Json
    Run $fixture 'Discard' | Out-Null
    $zipWasRemoved = -not (Test-Path (Join-Path $current $state.ArchiveName))
    $stateWasRemoved = -not (Test-Path (Join-Path $current 'freeze.json'))
    Assert ($zipWasRemoved -and $stateWasRemoved) 'Discard left frozen artifacts.'
    $restoredReviewBytes = [IO.File]::ReadAllBytes($fixture.Review)
    $reviewWasRestored = [Convert]::ToBase64String($restoredReviewBytes) -ceq
        [Convert]::ToBase64String($original)
    Assert $reviewWasRestored 'Discard did not restore original review bytes.'
    $discardCommitMessage = Invoke-TestGit $fixture.Checkout @('log', '-1', '--pretty=%s')
    Assert ($discardCommitMessage -ceq 'Reopen release review v1.2.3') 'Discard did not commit reopened review.'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    Run $fixture 'Freeze' | Out-Null
    $current = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish\Current release'
    $state = Get-Content (Join-Path $current 'freeze.json') -Raw | ConvertFrom-Json
    Invoke-TestGit $fixture.Checkout @('tag', '-a', 'v1.2.3', '-m', 'synthetic accepted release') | Out-Null
    ExpectFail {
        Run $fixture 'Discard'
    } 'tag v1.2.3 exists'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    Run $fixture 'Freeze' | Out-Null
    $current = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish\Current release'
    $state = Get-Content (Join-Path $current 'freeze.json') -Raw | ConvertFrom-Json
    Invoke-TestGit $fixture.Checkout @('tag', '-a', 'v1.2.3', '-m', 'wrong target', $state.ReviewedCommit) | Out-Null
    ExpectFail {
        Run $fixture 'Advance'
    } 'must point to freeze commit'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    Run $fixture 'Freeze' | Out-Null
    $current = Join-Path $fixture.Mas 'AddOns\InventoryCompanion\Publish\Current release'
    $state = Get-Content (Join-Path $current 'freeze.json') -Raw | ConvertFrom-Json
    Invoke-TestGit $fixture.Checkout @('tag', '-a', 'v1.2.3', '-m', 'synthetic accepted release', $state.FreezeCommit) | Out-Null
    Run $fixture 'Advance' | Out-Null
    $manifest = [IO.File]::ReadAllText((Join-Path $fixture.Checkout 'InventoryCompanion.txt'))
    $init = [IO.File]::ReadAllText((Join-Path $fixture.Checkout 'Core\Init.lua'))
    $change = [IO.File]::ReadAllText((Join-Path $fixture.Checkout 'Project\Publishing\Source Documents\Changelog.bbcode'))
    $manifestVersionUpdated = $manifest.Contains('## Version: 1.2.4')
    $addonVersionUpdated = $manifest.Contains('## AddOnVersion: 10204')
    $initVersionUpdated = $init.Contains('Version = "1.2.4"')
    Assert ($manifestVersionUpdated -and $addonVersionUpdated -and $initVersionUpdated) 'Advance did not bump manifest/init versions.'
    $currentVersionHeadingCount = [regex]::Matches($change, '(?i)\[current version\]').Count
    $currentVersionHeadingIndex = $change.IndexOf('[current version]')
    $previousVersionHeadingIndex = $change.IndexOf('[SIZE="2"][B]1.2.3')
    $currentVersionIsInsertedOnce = $currentVersionHeadingCount -eq 1
    $currentVersionIsFirst = $currentVersionHeadingIndex -lt $previousVersionHeadingIndex
    Assert (
        $currentVersionIsInsertedOnce -and $currentVersionIsFirst
    ) 'Advance did not insert one current-version section before prior history.'
    $stateWasRemoved = -not (Test-Path (Join-Path $current 'freeze.json'))
    $zipWasRemoved = -not (Test-Path (Join-Path $current $state.ArchiveName))
    Assert ($stateWasRemoved -and $zipWasRemoved) 'Advance did not remove frozen artifacts.'
    Assert ((Invoke-TestGit $fixture.Checkout @('log', '-1', '--pretty=%s')) -ceq 'Advance to 1.2.4') 'Advance commit message is wrong.'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
$fixture = NewFixture
$fixtures.Add($fixture)
try {
    $original = [IO.File]::ReadAllText($fixture.Review)
    $row = [regex]::Match($original, '(?m)^\| \*\*Extra:\*\*.*\r?\n')
    Assert (!$row.Success) 'The fixture review already has the extra row.'
    $templatePath = Join-Path $fixture.Mas 'Processes\Templates\ReleaseReview.md'
    $extra = "| **Extra:** A row that only the template has. |  |  |`n"
    [IO.File]::WriteAllText($templatePath, $original.Replace('| **Package and installation:** Exclude', "$extra| **Package and installation:** Exclude"))
    ExpectFail {
        Run $fixture 'Freeze'
    } "lacks 1 of the template's 4 rows"
    [IO.File]::WriteAllText($fixture.Review, $original + "`n### Notes`n" + $extra)
    Commit $fixture.Checkout 'Put the row in the wrong section'
    ExpectFail {
        Run $fixture 'Freeze'
    } "lacks 1 of the template's 4 rows"
    [IO.File]::WriteAllText($fixture.Review, $original)
    Commit $fixture.Checkout 'Restore the review'
    [IO.File]::WriteAllText($templatePath, $original)

    Assert ((@(Run $fixture 'Check') -join '') -match 'ESOUI rules check passed') 'Check refused a sound add-on.'
    [IO.File]::WriteAllText((Join-Path $fixture.Checkout 'Core\Support.lua'), 'GetItemId = function() end')
    Commit $fixture.Checkout 'Replace a game function'
    $identity = Get-RuntimeIdentity $fixture.Profile
    $changed = [regex]::Replace($original, 'runtime identity: [A-Fa-f0-9]{64}', "runtime identity: $identity")
    [IO.File]::WriteAllText($fixture.Review, $changed)
    Commit $fixture.Checkout 'Review the change'
    foreach ($refusing in @('Check', 'Freeze')) {
        ExpectFail {
            Run $fixture $refusing
        } "replaces the game's GetItemId"
    }
    $accepted = "- ESOUI check ``replaced GetItemId Core/Support.lua`` accepted: synthetic reason`n"
    [IO.File]::WriteAllText($fixture.Review, $changed.Replace('- No findings identified', "$accepted- No findings identified"))
    Commit $fixture.Checkout 'Explain the finding'
    Assert ((@(Run $fixture 'Freeze') -join '') -match 'Frozen release: 1\.2\.3') 'Freeze refused an accepted finding.'
}
finally {
    Cleanup $fixture
    $fixtures.Remove($fixture)
}
Write-Output "Package release tests passed: $assertions assertions."
