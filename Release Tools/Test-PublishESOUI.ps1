#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'AddonProfile.ps1')
$script:assertions = 0
$script:requests = [Collections.Generic.List[object]]::new()
$script:status = 202
$script:response = '{"SUCCESS":"Accepted"}'
$script:originalToken = $env:ESOUI_TOKEN
$script:originalLocal = $env:LOCALAPPDATA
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
function Invoke-WebRequest {
    param($Uri, $Headers, $MaximumRedirection, $SkipHttpErrorCheck, $Method, $Form)
    $script:requests.Add([pscustomobject]@{
            Uri    =$Uri
            Method =$Method
            Form   =$Form
        })
    return [pscustomobject]@{
        StatusCode = 202
        Content = '{"SUCCESS":"Accepted"}'
    }
}
function Write-Zip([string]$path, [hashtable]$entries) {
    if (Test-Path $path) {
        Remove-Item $path -Force
    }
    $zip = [IO.Compression.ZipFile]::Open($path, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($key in $entries.Keys) {
            $entry = $zip.CreateEntry("InventoryCompanion/$key")
            $stream = $entry.Open()
            try {
                $bytes = [Text.Encoding]::UTF8.GetBytes([string]$entries[$key])
                $stream.Write($bytes, 0, $bytes.Length)
            }
            finally {
                $stream.Dispose()
            }
        }
    }
    finally {
        $zip.Dispose()
    }
}
function Build-Freeze([object]$fixture, [hashtable]$docs) {
    $manifestLines = @(
        '## Title: InventoryCompanion'
        '## SavedVariables: InventoryCompanion_SavedVariables InventoryCompanion_Diagnostics'
        '## Version: 1.2.3'
        '## AddOnVersion: 10203'
        'Core/Init.lua'
    )
    $manifest = ($manifestLines -join "`n") + "`n"
    $init = @'
    Name = "InventoryCompanion",
    SettingsName = "InventoryCompanion_SavedVariables",
    Version = "1.2.3",
'@
    $files = @{
        'InventoryCompanion.txt' =$manifest
        'Core/Init.lua'          =$init
        'ReadMe.bbcode'          =$docs['ReadMe.bbcode']
        'Changelog.bbcode'       =$docs['Changelog.bbcode']
        'ReleaseReview.md'       =$docs['ReleaseReview.md']
    }
    foreach ($filePath in $files.Keys) {
        $dest = Join-Path $fixture.Checkout $filePath
        $null = New-Item -ItemType Directory -Path (Split-Path $dest -Parent) -Force
        [IO.File]::WriteAllText($dest, [string]$files[$filePath], [Text.UTF8Encoding]::new($false))
    }
    $addonProfile = Get-AddonProfile -Name InventoryCompanion -ProfileRoot $fixture.ProfileRoot
    $runtime = Get-RuntimeIdentity $addonProfile
    $reviewLines = @(
        'Status: [Approved for Release]'
        'Release version: 1.2.3'
        'Release commit: aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
        "- UAT: PASS; runtime identity: $runtime; synthetic UAT observation."
    )
    $files['ReleaseReview.md'] = $reviewLines -join "`n"
    [IO.File]::WriteAllText((Join-Path $fixture.Checkout 'ReleaseReview.md'), $files['ReleaseReview.md'], [Text.UTF8Encoding]::new($false))
    $docs['ReleaseReview.md'] = $files['ReleaseReview.md']
    $records = @(foreach ($filePath in $files.Keys) {
            @{
                Path =$filePath
                Hash =(Get-FileHash -LiteralPath (Join-Path $fixture.Checkout $filePath) -Algorithm SHA256).Hash
            }
        })
    $zipPath = Join-Path $fixture.Current 'InventoryCompanion-v1.2.3.zip'
    $entries = @{
    }
    foreach ($filePath in $files.Keys) {
        $entries[$filePath] = [IO.File]::ReadAllText((Join-Path $fixture.Checkout $filePath))
    }
    Write-Zip $zipPath $entries
    $state = [ordered]@{
        Schema = 2
        Addon = 'InventoryCompanion'
        Version = '1.2.3'
        ReleaseMode = 'Review'
        ReviewedCommit = ('a' * 40)
        FreezeCommit = ('b' * 40)
        ArchiveName = 'InventoryCompanion-v1.2.3.zip'
        ArchiveSha256 = (Get-FileHash $zipPath -Algorithm SHA256).Hash
        RuntimeIdentity = $runtime
        Records = $records
    }
    $state | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $fixture.Current 'freeze.json') -Encoding utf8
}
function NewFixture {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('publish-test-' + [guid]::NewGuid().ToString('N'))
    $mas = Join-Path $root 'MAS'
    $tools = Join-Path $mas 'Release Tools'
    $profiles = Join-Path $mas 'Release Profiles'
    $current = Join-Path $mas 'AddOns\InventoryCompanion\Publish\Current release'
    $checkout = Join-Path $root 'live\AddOns\InventoryCompanion'
    $null = New-Item -ItemType Directory -Path $tools, $profiles, $current, $checkout -Force
    foreach ($file in @('AddonProfile.ps1', 'ReleaseWaiver.ps1', 'Publish-ESOUI.ps1')) {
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
        AddonId = 123
    }
    OfflineTestEntryPoint = `$null
    Capabilities = @{
        PackageRelease = `$true
        Publish = `$true
    }
    Unsupported = @{
        PackageRelease = ''
        Publish = ''
        OfflineTestEntryPoint = 'No test entry point.'
    }
}
"@
    [IO.File]::WriteAllText((Join-Path $profiles 'InventoryCompanion.psd1'), $profileContents, [Text.UTF8Encoding]::new($false))
    $fixture = [pscustomobject]@{
        Root        =$root
        Mas         =$mas
        Tool        =(Join-Path $tools 'Publish-ESOUI.ps1')
        ProfileRoot =$profiles
        Checkout    =$checkout
        Current     =$current
        Docs        =@{
        }
    }
    $fixture.Docs['ReadMe.bbcode'] = '[b]Synthetic description[/b]'
    $fixture.Docs['Changelog.bbcode'] = '[b]Synthetic changes[/b]'
    $fixture.Docs['ReleaseReview.md'] = ''
    Build-Freeze $fixture $fixture.Docs
    return $fixture
}
function Run([object]$fixture, [hashtable]$uploadArgs) {
    & $fixture.Tool -Addon InventoryCompanion -ProfileRoot $fixture.ProfileRoot @uploadArgs
}
function Cleanup([object]$fixture) {
    if (Test-Path -LiteralPath $fixture.Root) {
        Remove-Item -LiteralPath $fixture.Root -Recurse -Force
    }
}
$env:ESOUI_TOKEN = 'synthetic-token'
$script:status = 202
$script:response = '{"SUCCESS":"Accepted"}'
$env:ESOUI_TOKEN = 'synthetic-token'
$fixtures = [Collections.Generic.List[object]]::new()
try {
    $fixture = NewFixture
    $fixtures.Add($fixture)
    $uploadArgs = @{
        Compatible ='12.1.6'
        Id         =123
        Confirm    =$false
        WhatIf     =$true
    }
    $output = @(Run $fixture $uploadArgs)
    Assert ($requests.Count -eq 0) 'Test WhatIf must not contact ESOUI.'
    Assert (($output -join "`n") -match 'InventoryCompanion-v1.2.3.zip') 'Valid frozen package should reach ShouldProcess.'
    $output = @(Run $fixture ($uploadArgs + @{
                Action = 'Publish'
            }))
    Assert ($requests.Count -eq 0) 'Publish WhatIf must not contact ESOUI.'
    Assert (($output -join "`n") -match 'InventoryCompanion-v1.2.3.zip') 'Publish should validate and reach ShouldProcess.'
}
finally {
    foreach ($fixtureToClean in $fixtures) {
        Cleanup $fixtureToClean
    }
    $fixtures.Clear()
}
$fixture = NewFixture
try {
    $uploadArgs = @{
        Compatible ='12.1.6'
        Id         =123
        Confirm    =$false
    }
    $state = Get-Content (Join-Path $fixture.Current 'freeze.json') -Raw | ConvertFrom-Json
    $zip = Join-Path $fixture.Current $state.ArchiveName
    [IO.File]::AppendAllText($zip, 'corrupt')
    $requests.Clear()
    ExpectFail {
        Run $fixture $uploadArgs
    } 'SHA256'
    Assert ($requests.Count -eq 0) 'Hash mismatch contacted ESOUI.'
}
finally {
    Cleanup $fixture
}
$fixture = NewFixture
try {
    $uploadArgs = @{
        Compatible ='12.1.6'
        Id         =123
        Confirm    =$false
    }
    $statePath = Join-Path $fixture.Current 'freeze.json'
    $state = Get-Content $statePath -Raw | ConvertFrom-Json
    $zip = Join-Path $fixture.Current $state.ArchiveName
    $entries = @{
    }
    foreach ($record in $state.Records) {
        $entries[$record.Path] = [IO.File]::ReadAllText((Join-Path $fixture.Checkout $record.Path))
    }
    $entries['Extra.lua'] = 'unexpected'
    Write-Zip $zip $entries
    $state.ArchiveSha256 = (Get-FileHash $zip -Algorithm SHA256).Hash
    $state | ConvertTo-Json -Depth 5 | Set-Content $statePath -Encoding utf8
    $requests.Clear()
    ExpectFail {
        Run $fixture $uploadArgs
    } 'Unexpected ZIP entry'
    Assert ($requests.Count -eq 0) 'Extra entry contacted ESOUI.'
}
finally {
    Cleanup $fixture
}
$fixture = NewFixture
try {
    $uploadArgs = @{
        Compatible ='12.1.6'
        Id         =123
        Confirm    =$false
    }
    $statePath = Join-Path $fixture.Current 'freeze.json'
    $state = Get-Content $statePath -Raw | ConvertFrom-Json
    $zip = Join-Path $fixture.Current $state.ArchiveName
    $entries = @{
    }
    foreach ($record in $state.Records) {
        $entries[$record.Path] = [IO.File]::ReadAllText((Join-Path $fixture.Checkout $record.Path))
    }
    $entries['Core/Init.lua'] = 'modified runtime'
    Write-Zip $zip $entries
    $state.ArchiveSha256 = (Get-FileHash $zip -Algorithm SHA256).Hash
    $state | ConvertTo-Json -Depth 5 | Set-Content $statePath -Encoding utf8
    $requests.Clear()
    ExpectFail {
        Run $fixture $uploadArgs
    } 'differs from freeze.json record'
    Assert ($requests.Count -eq 0) 'Runtime mismatch contacted ESOUI.'
}
finally {
    Cleanup $fixture
}
$fixture = NewFixture
try {
    $uploadArgs = @{
        Compatible ='12.1.6'
        Id         =123
        Confirm    =$false
    }
    $statePath = Join-Path $fixture.Current 'freeze.json'
    $state = Get-Content $statePath -Raw | ConvertFrom-Json
    $zip = Join-Path $fixture.Current $state.ArchiveName
    $entries = @{
    }
    foreach ($record in $state.Records) {
        $entries[$record.Path] = [IO.File]::ReadAllText((Join-Path $fixture.Checkout $record.Path))
    }
    $entries.Remove('Changelog.bbcode')
    Write-Zip $zip $entries
    $state.ArchiveSha256 = (Get-FileHash $zip -Algorithm SHA256).Hash
    $state | ConvertTo-Json -Depth 5 | Set-Content $statePath -Encoding utf8
    $requests.Clear()
    ExpectFail {
        Run $fixture $uploadArgs
    } 'missing entries'
    Assert ($requests.Count -eq 0) 'Missing entry contacted ESOUI.'
}
finally {
    Cleanup $fixture
}
$fixture = NewFixture
try {
    $uploadArgs = @{
        Compatible ='12.1.6'
        Id         =123
        Confirm    =$false
    }
    $statePath = Join-Path $fixture.Current 'freeze.json'
    $state = Get-Content $statePath -Raw | ConvertFrom-Json
    $zip = Join-Path $fixture.Current $state.ArchiveName
    $entries = @{
    }
    foreach ($record in $state.Records) {
        $entries[$record.Path] = [IO.File]::ReadAllText((Join-Path $fixture.Checkout $record.Path))
    }
    $entries['ReleaseReview.md'] = "Status: [Not Approved]`nRelease version: 1.2.3"
    $rr = @($state.Records | Where-Object Path -EQ 'ReleaseReview.md')[0]
    $rr.Hash = Get-FileSha256 ([Text.Encoding]::UTF8.GetBytes($entries['ReleaseReview.md']))
    Write-Zip $zip $entries
    $state.ArchiveSha256 = (Get-FileHash $zip -Algorithm SHA256).Hash
    $state | ConvertTo-Json -Depth 5 | Set-Content $statePath -Encoding utf8
    $requests.Clear()
    ExpectFail {
        Run $fixture $uploadArgs
    } 'Frozen review must approve'
    Assert ($requests.Count -eq 0) 'Unapproved review contacted ESOUI.'
}
finally {
    Cleanup $fixture
}
$fixture = NewFixture
try {
    $uploadArgs = @{
        Compatible ='12.1.6'
        Id         =123
        Confirm    =$false
    }
    [IO.File]::WriteAllText((Join-Path $fixture.Checkout 'ReadMe.bbcode'), 'changed ReadMe', [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $fixture.Checkout 'Changelog.bbcode'), 'changed Changelog', [Text.UTF8Encoding]::new($false))
    $requests.Clear()
    ExpectFail {
        Run $fixture $uploadArgs
    } 'differs from frozen ZIP'
    $warnings = @()
    $overrideArgs = @{
        Addon = 'InventoryCompanion'
        ProfileRoot = $fixture.ProfileRoot
        Compatible = '12.1.6'
        Id = 123
        Confirm = $false
        WhatIf = $true
        AllowDocumentationMismatch = $true
        WarningVariable = 'warnings'
    }
    $out = @(& $fixture.Tool @overrideArgs)
    Assert ($requests.Count -eq 0) 'Documentation mismatch WhatIf contacted ESOUI.'
    Assert (($out -join "`n") -match 'InventoryCompanion-v1.2.3.zip') 'Documentation override must reach ShouldProcess.'
    $warningCountIsCorrect = @($warnings).Count -eq 2
    $readmeWarningIsPresent = $warnings[0].Message.Contains('ReadMe.bbcode')
    $changelogWarningIsPresent = $warnings[1].Message.Contains('Changelog.bbcode')
    Assert (
        $warningCountIsCorrect -and $readmeWarningIsPresent -and $changelogWarningIsPresent
    ) 'Mismatch warning must name each differing document.'
}
finally {
    Cleanup $fixture
}
Write-Output "ESOUI publication tests passed: $assertions assertions."
