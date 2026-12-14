#Requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot "ReleaseWaiver.ps1")
$fixture = Join-Path $env:TEMP ("upload-test-" + [guid]::NewGuid().ToString("N"))
$originalToken = $env:ESOUI_TOKEN
$originalLocalAppData = $env:LOCALAPPDATA
$requests = [System.Collections.Generic.List[object]]::new()
$status = 202
$body = '{"SUCCESS":"Accepted"}'
$networkFailure = $false
$assertions = @{ Passed = 0 }

function Assert([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
    $assertions.Passed++
}

function Assert-Fails([scriptblock]$Command, [string]$Message) {
    try {
        & $Command | Out-Null
    } catch {
        Assert ($_.Exception.Message.Contains($Message)) "Unexpected failure: $($_.Exception.Message)"
        return
    }
    throw "Expected failure containing: $Message"
}

function Invoke-WebRequest {
    param($Uri, $Headers, $MaximumRedirection, $SkipHttpErrorCheck, $Method, $Form)
    Assert ($Uri.StartsWith("https://api.esoui.com/addons/")) "Unexpected API host."
    Assert ($Headers["x-api-token"] -eq "synthetic-token") "Missing token header."
    Assert ($MaximumRedirection -eq 0) "Credential-bearing redirects must be disabled."
    $requests.Add([pscustomobject]@{ Uri = $Uri; Method = $Method; Form = $Form })
    if ($networkFailure) { throw "Synthetic transport failure with synthetic-token" }
    return [pscustomobject]@{ StatusCode = $status; Content = $body }
}

function curl.exe {
    $header = @($input) -join ""
    Assert ($header -eq "x-api-token: synthetic-token") "curl must receive the token through stdin."
    Assert (-not ($args -join " ").Contains("synthetic-token")) "Token must not appear in curl arguments."
    $global:LASTEXITCODE = 0
    '[{"id":123,"title":"Synthetic addon"}]'
    '200'
}

function Read-Host {
    param([string]$Prompt, [switch]$AsSecureString)
    Assert $AsSecureString.IsPresent "Token entry must be hidden."
    return ConvertTo-SecureString "synthetic-token" -AsPlainText -Force
}

function Write-FixtureArchive {
    param([string]$Path, [string]$Omit = "", [string]$Duplicate = "")
    $archive = [System.IO.Compression.ZipFile]::Open($Path, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($name in @($documents.Keys) + @($runtimeEntries.Keys)) {
            if ($name -eq $Omit) { continue }
            $copies = if ($name -eq $Duplicate) { 2 } else { 1 }
            for ($index = 0; $index -lt $copies; $index++) {
                $entry = $archive.CreateEntry("InventoryCompanion/$name")
                $stream = $entry.Open()
                try {
                    $bytes = [System.IO.File]::ReadAllBytes((Join-Path $current $name))
                    $stream.Write($bytes, 0, $bytes.Length)
                } finally {
                    $stream.Dispose()
                }
            }
        }
    } finally {
        $archive.Dispose()
    }
}

function Assert-ArchiveIntegrityFailures {
    $cleanBytes = [System.IO.File]::ReadAllBytes($retainedZip)
    foreach ($case in @(
        @{ Name = "InventoryCompanion/InventoryCompanion.txt"; Mode = "change"; Error = "differs from its frozen candidate record" }
        @{ Name = "InventoryCompanion/Core/Init.lua"; Mode = "change"; Error = "differs from its frozen candidate record" }
        @{ Name = "InventoryCompanion/Core/Extra.lua"; Mode = "add"; Error = "Unexpected archive entry" }
        @{ Name = "InventoryCompanion/Core/Init.lua"; Mode = "missing"; Error = "exactly one runtime entry" }
        @{ Name = "InventoryCompanion/Core/Init.lua"; Mode = "duplicate"; Error = "exactly one runtime entry" }
    )) {
        [System.IO.File]::WriteAllBytes($retainedZip, $cleanBytes)
        $archive = [System.IO.Compression.ZipFile]::Open($retainedZip, [System.IO.Compression.ZipArchiveMode]::Update)
        try {
            if ($case.Mode -in @("change", "missing")) { $archive.GetEntry($case.Name).Delete() }
            if ($case.Mode -ne "missing") {
                $entry = $archive.CreateEntry($case.Name)
                $writer = [System.IO.StreamWriter]::new($entry.Open())
                try { $writer.Write("synthetic modification") } finally { $writer.Dispose() }
            }
        } finally { $archive.Dispose() }
        Copy-Item -LiteralPath $retainedZip -Destination $currentZip -Force
        $requests.Clear()
        Assert-Fails { & $scriptPath @arguments } $case.Error
        Assert ($requests.Count -eq 0) "Invalid archive must not contact ESOUI."
    }
    [System.IO.File]::WriteAllBytes($retainedZip, $cleanBytes)
    Copy-Item -LiteralPath $retainedZip -Destination $currentZip -Force
}

try {
    $null = New-Item -ItemType Directory -Path $fixture
    $env:LOCALAPPDATA = $fixture
    $masRoot = Join-Path $fixture 'MAS'
    $toolsRoot = Join-Path $masRoot 'Release Tools'
    $profileRoot = Join-Path $masRoot 'Release Profiles'
    $masAddonRoot = Join-Path $masRoot 'AddOns\InventoryCompanion'
    $publishRoot = Join-Path $masAddonRoot 'Publish'
    $null = New-Item -ItemType Directory -Path $toolsRoot, $profileRoot, $publishRoot -Force
    $scriptPath = Join-Path $toolsRoot "Publish-ESOUI.ps1"
    foreach ($toolName in @('Publish-ESOUI.ps1', 'ReleaseWaiver.ps1', 'AddonProfile.ps1')) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $toolName) -Destination (Join-Path $toolsRoot $toolName)
    }
    $fixtureDevRoot = Join-Path $fixture 'live\AddOns\InventoryCompanion_DEV'
    $profileText = [System.IO.File]::ReadAllText((Join-Path (Split-Path $PSScriptRoot -Parent) 'Release Profiles\InventoryCompanion.psd1'))
    $profileText = $profileText.Replace('C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\InventoryCompanion_DEV', $fixtureDevRoot).Replace('AddonId = 4997', 'AddonId = 123')
    [System.IO.File]::WriteAllText((Join-Path $profileRoot 'InventoryCompanion.psd1'), $profileText)
    $profile = Get-AddonProfile -Name InventoryCompanion -ProfileRoot $profileRoot
    $brokenProfileRoot = Join-Path $fixture 'Broken Profiles'
    $null = New-Item -ItemType Directory -Path $brokenProfileRoot
    [System.IO.File]::WriteAllText((Join-Path $brokenProfileRoot 'Broken.psd1'), "@{ SchemaVersion = 1; Name = 'Broken' }")
    $protectedTarget = Join-Path $masRoot 'AddOns\Broken\Publish\sentinel.txt'
    $null = New-Item -ItemType Directory -Path (Split-Path $protectedTarget -Parent) -Force
    Set-Content -LiteralPath $protectedTarget -Value 'must remain'
    $protectedTargetHash = (Get-FileHash -LiteralPath $protectedTarget -Algorithm SHA256).Hash
    Assert-Fails { & $scriptPath -Addon Broken -ProfileRoot $brokenProfileRoot -Action Test -Compatible '12.1.6' -WhatIf } 'missing required field'
    Assert ((Get-FileHash -LiteralPath $protectedTarget -Algorithm SHA256).Hash -eq $protectedTargetHash) 'Invalid profile changed an unrelated target.'
    $stateRoot = Join-Path $publishRoot ".release-test"
    $current = Join-Path $publishRoot "Current release"
    $archiveRoot = Join-Path $publishRoot "Archive"
    foreach ($directory in @($stateRoot, $current, $archiveRoot)) {
        $null = New-Item -ItemType Directory -Path $directory -Force
    }
    $statePath = Join-Path $stateRoot "state.json"
    $documents = @{
        "ReadMe.bbcode" = "[b]Synthetic description[/b]"
        "Changelog.bbcode" = "[b]Synthetic changes[/b]"
        "ReleaseReview.md" = "Status: [Approved for Release]`nRelease version: 1.2.3"
    }
    foreach ($name in $documents.Keys) {
        $documents[$name] | Set-Content -LiteralPath (Join-Path $current $name)
    }
    $runtimeEntries = @{
        "InventoryCompanion.txt" = "## Title: InventoryCompanion"
        "Core/Init.lua" = "synthetic release runtime"
    }
    $runtimePath = Join-Path $current "Core\Init.lua"
    $null = New-Item -ItemType Directory -Path (Split-Path $runtimePath -Parent) -Force
    $devInitBytes = [System.Text.Encoding]::UTF8.GetBytes("    Name = `"InventoryCompanion_DEV`",`n    SettingsName = `"InventoryCompanion_SavedVariables_dev`",`n")
    $releaseInitBytes = Convert-InstallationInit $devInitBytes "DEV" $profile
    [System.IO.File]::WriteAllBytes($runtimePath, $releaseInitBytes)
    [System.IO.File]::WriteAllText((Join-Path $current "InventoryCompanion.txt"), $runtimeEntries["InventoryCompanion.txt"])
    $candidateRecords = @(
        @{ Path = "InventoryCompanion.txt"; Hash = (Get-FileHash -LiteralPath (Join-Path $current "InventoryCompanion.txt")).Hash }
        @{ Path = "Core\Init.lua"; Hash = (Get-FileHash -LiteralPath $runtimePath).Hash }
    )
    $normalState = @{
        Completed = $true
        Version = "1.2.3"
        RuntimeFiles = @("Core\Init.lua")
        Candidate = $candidateRecords
    }
    $normalState | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $statePath
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $currentZip = Join-Path $current "InventoryCompanion-v1.2.3.zip"
    $retainedZip = Join-Path $archiveRoot "InventoryCompanion-v1.2.3.zip"
    Write-FixtureArchive $retainedZip
    Copy-Item -LiteralPath $retainedZip -Destination $currentZip
    $originalZip = [System.IO.File]::ReadAllBytes($retainedZip)
    $unrelatedTarget = Join-Path $masRoot 'AddOns\Unrelated\Publish\sentinel.txt'
    $null = New-Item -ItemType Directory -Path (Split-Path $unrelatedTarget -Parent) -Force
    Set-Content -LiteralPath $unrelatedTarget -Value 'unrelated upload fixture'
    $unrelatedTargetHash = (Get-FileHash -LiteralPath $unrelatedTarget -Algorithm SHA256).Hash
    $env:ESOUI_TOKEN = "synthetic-token"
    $arguments = @{ Addon = "InventoryCompanion"; ProfileRoot = $profileRoot; Id = 123; Compatible = "12.1.6"; Confirm = $false }

    & $scriptPath @arguments -WhatIf | Out-Null
    Assert ($requests.Count -eq 0) "WhatIf must not send requests."
    & $scriptPath @arguments | Out-Null
    Assert ($requests.Count -eq 1 -and $requests[0].Uri.EndsWith("/updatetest")) "Default must only test."
    $form = $requests[0].Form
    Assert ($form.id -eq "123" -and $form.version -eq "1.2.3" -and $form.compatible -eq "12.1.6") "Incorrect release metadata."
    Assert ($form.description.Trim() -eq $documents["ReadMe.bbcode"]) "Incorrect description."
    Assert ($form.changelog.Trim() -eq $documents["Changelog.bbcode"]) "Incorrect changelog."
    Assert ($form.updatefile -is [System.IO.FileInfo]) "Upload must be a multipart file."
    Assert ($form.Count -eq 6) "Unexpected upload fields."
    Assert-ArchiveIntegrityFailures

    $requests.Clear()
    & $scriptPath @arguments -Action Publish | Out-Null
    Assert ($requests.Count -eq 2) "Publish must test before live upload."
    Assert ($requests[0].Uri.EndsWith("/updatetest") -and $requests[1].Uri.EndsWith("/update")) "Wrong endpoint order."

    $body = '[{"id":"12.1.6","interface":"101051"}]{"testDiagnostics":{"id":123}}'
    & $scriptPath @arguments | Out-Null
    $requests.Clear()
    & $scriptPath @arguments -Action Publish | Out-Null
    Assert ($requests.Count -eq 2 -and $requests[1].Uri.EndsWith("/update")) "Live responses may also prepend compatibility JSON."
    $body = '[{"id":"12.1.0","interface":"101051"}]{"testDiagnostics":{"id":123}}'
    Assert-Fails { & $scriptPath @arguments } "compatibility must be one of: 12.1.0"
    $status = 200
    $body = '{}{}'
    Assert-Fails { & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action List -Confirm:$false } "unexpected number"
    $status = 202
    $body = '{"SUCCESS":"Accepted"}'
    $requests.Clear()
    $status = 403
    Assert-Fails { & $scriptPath @arguments -Action Publish } "HTTP 403"
    Assert ($requests.Count -eq 1) "Failed test must block live submission."
    $status = 400
    $body = '{"ERROR":"Invalid token synthetic-token"}'
    Assert-Fails { & $scriptPath @arguments } 'Server response: {"ERROR":"Invalid token [redacted]"}'
    try {
        & $scriptPath @arguments | Out-Null
        throw "Expected HTTP error."
    } catch {
        Assert (-not $_.Exception.Message.Contains("synthetic-token")) "HTTP error must redact credentials."
    }
    $body = "<html>Bad request`nPlease check the request.</html>"
    Assert-Fails { & $scriptPath @arguments } "Server response: <html>Bad request Please check the request.</html>"
    $body = ""
    Assert-Fails { & $scriptPath @arguments } "(empty response body)"
    $body = "x" * 2100
    Assert-Fails { & $scriptPath @arguments } "[truncated]"
    $body = '{"SUCCESS":"Accepted"}'
    $status = 200
    Assert-Fails { & $scriptPath @arguments } "expected 202"
    $status = 202
    $body = '{"ERROR":"synthetic-token rejected"}'
    Assert-Fails { & $scriptPath @arguments } "[redacted] rejected"
    $body = 'null'
    Assert-Fails { & $scriptPath @arguments } "empty response"
    $body = '{"SUCCESS":"Accepted"}'
    $networkFailure = $true
    Assert-Fails { & $scriptPath @arguments } "No automatic retry"
    $networkFailure = $false

    $requests.Clear()
    '{"Completed":false,"Version":"1.2.3"}' | Set-Content -LiteralPath $statePath
    Assert-Fails { & $scriptPath @arguments } "Finalize"
    $normalState | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $statePath
    $changedZip = Join-Path $current "changed.zip"
    [System.IO.File]::WriteAllText($changedZip, "changed ZIP")
    Move-Item -LiteralPath $changedZip -Destination $currentZip -Force
    Assert-Fails { & $scriptPath @arguments } "ZIP differs"
    Copy-Item -LiteralPath $retainedZip -Destination $currentZip
    foreach ($name in $documents.Keys) {
        "changed" | Set-Content -LiteralPath (Join-Path $current $name)
        Assert-Fails { & $scriptPath @arguments } "documentation differs"
        $documents[$name] | Set-Content -LiteralPath (Join-Path $current $name)
    }
    $requests.Clear()
    $changedChangelog = "[b]Updated synthetic changes[/b]"
    $changedChangelog | Set-Content -LiteralPath (Join-Path $current "Changelog.bbcode")
    $mismatchWarnings = @()
    & $scriptPath @arguments -AllowDocumentationMismatch -WarningVariable mismatchWarnings | Out-Null
    Assert ($requests.Count -eq 1 -and $requests[0].Uri.EndsWith("/updatetest")) "Documentation override must remain a non-saving test by default."
    Assert ($requests[0].Form.changelog.Trim() -eq $changedChangelog) "Documentation override must upload the current Changelog."
    Assert (@($mismatchWarnings).Count -eq 1 -and $mismatchWarnings[0].Message.Contains("Changelog.bbcode")) "Documentation override must report the differing file."
    $documents["Changelog.bbcode"] | Set-Content -LiteralPath (Join-Path $current "Changelog.bbcode")
    $requests.Clear()
    [System.IO.File]::WriteAllText($changedZip, "changed ZIP")
    Move-Item -LiteralPath $changedZip -Destination $currentZip -Force
    Assert-Fails { & $scriptPath @arguments -AllowDocumentationMismatch } "ZIP differs"
    Copy-Item -LiteralPath $retainedZip -Destination $currentZip
    Assert-Fails { & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action List -AllowDocumentationMismatch -Confirm:$false } "requires -Action Test or Publish"
    foreach ($variant in @("missing", "duplicate")) {
        Remove-Item -LiteralPath $retainedZip
        if ($variant -eq "missing") {
            Write-FixtureArchive $retainedZip -Omit "ReadMe.bbcode"
        } else {
            Write-FixtureArchive $retainedZip -Duplicate "ReadMe.bbcode"
        }
        Copy-Item -LiteralPath $retainedZip -Destination $currentZip
        Assert-Fails { & $scriptPath @arguments -AllowDocumentationMismatch } "exactly one"
    }
    [System.IO.File]::WriteAllBytes($retainedZip, $originalZip)
    Copy-Item -LiteralPath $retainedZip -Destination $currentZip
    "Status: [Not Approved]`nRelease version: 1.2.3" | Set-Content -LiteralPath (Join-Path $current "ReleaseReview.md")
    Remove-Item -LiteralPath $retainedZip
    Write-FixtureArchive $retainedZip
    Copy-Item -LiteralPath $retainedZip -Destination $currentZip
    Assert-Fails { & $scriptPath @arguments } "must approve"
    $waiverEvidence = Join-Path $fixtureDevRoot "Project\Tests\Evidence\synthetic-diagnostic.txt"
    $null = New-Item -ItemType Directory -Path (Split-Path $waiverEvidence -Parent) -Force
    Set-Content -LiteralPath $waiverEvidence -Value "Synthetic diagnostic." -Encoding UTF8
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $sourceFileHash = [System.BitConverter]::ToString($sha.ComputeHash($devInitBytes)).Replace("-", "") } finally { $sha.Dispose() }
    $runtimeIdentity = Get-HotfixRuntimeIdentity @([pscustomobject]@{ Path = "Core\Init.lua"; Hash = $sourceFileHash }) @("Core\Init.lua") $profile
    $candidateIdentity = (@($candidateRecords | ForEach-Object { "$($_.Path)|$($_.Hash)" } | Sort-Object) -join "`n")
    $candidateSha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $candidateHash = [System.BitConverter]::ToString(
            $candidateSha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($candidateIdentity))
        ).Replace("-", "")
    } finally { $candidateSha.Dispose() }
    @{
        Completed = $true
        Version = "1.2.3"
        ReleaseMode = "Hotfix"
        RuntimeFiles = @("Core\Init.lua")
        Sources = @(@{ Path = "Core\Init.lua"; Hash = $sourceFileHash })
        Candidate = $candidateRecords
    } | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $statePath
    $documents["ReleaseReview.md"] = @"
# Hotfix Release Waiver

Status: [Hotfix Waiver - Package Verified]
Waiver authorized by: @Tim-P
Waiver authorized (UTC): 2000-01-01T00:00:00Z
Release version: 1.2.3
Hotfix reason: Synthetic hotfix fixture.
Source identity: synthetic source
Full standards review: SKIPPED
Waiver scope: Skip the full release standards review for this hotfix only.
Candidate SHA256: $candidateHash
Focused synthetic tests: 1/1 passed
DEV diagnostic: 88/88 passed; runtime version=1.2.3
DEV diagnostic evidence: Project\Tests\Evidence\synthetic-diagnostic.txt
UAT runtime identity: $runtimeIdentity
DEV UAT report: The user confirms DEV testing was fine with no issues.
Package verification: PASS — Finalize verified the package and retained archive.
Publication approval: NOT GRANTED
"@
    Set-Content -LiteralPath (Join-Path $current "ReleaseReview.md") -Value $documents["ReleaseReview.md"] -Encoding UTF8
    Remove-Item -LiteralPath $retainedZip, $currentZip
    Write-FixtureArchive $retainedZip
    Copy-Item -LiteralPath $retainedZip -Destination $currentZip
    $requests.Clear()
    & $scriptPath @arguments | Out-Null
    Assert ($requests.Count -eq 1 -and $requests[0].Uri.EndsWith("/updatetest")) "Authorized hotfix waiver must permit a non-saving test upload."
    Assert-ArchiveIntegrityFailures
    $requests.Clear()
    $invalidWaiver = $documents["ReleaseReview.md"].Replace("Full standards review: SKIPPED", "Full standards review: COMPLETE")
    Set-Content -LiteralPath (Join-Path $current "ReleaseReview.md") -Value $invalidWaiver -Encoding UTF8
    Remove-Item -LiteralPath $retainedZip, $currentZip
    Write-FixtureArchive $retainedZip
    Copy-Item -LiteralPath $retainedZip -Destination $currentZip
    Assert-Fails { & $scriptPath @arguments } "Full standards review: SKIPPED"
    Assert ($requests.Count -eq 0) "Invalid hotfix waivers must not contact ESOUI."
    Assert-Fails { & $scriptPath -Confirm:$false } "missing mandatory parameters: Addon"
    Assert ($requests.Count -eq 0) "Local validation failures must not contact ESOUI."

    $status = 200
    $body = '[{"id":123,"title":"Synthetic addon"}]'
    $listing = & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action List -Confirm:$false
    Assert ($listing.id -eq 123 -and $requests.Count -eq 1) "List must return authorized addon IDs."
    Assert ($requests[0].Uri.EndsWith("/list.json")) "Wrong list endpoint."
    $requests.Clear()
    $listing = & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action List -UseCurl -Confirm:$false
    Assert ($listing.id -eq 123 -and $requests.Count -eq 0) "curl diagnosis must use only the curl transport."
    Assert-Fails { & $scriptPath @arguments -UseCurl } "requires -Action List"
    foreach ($paddedToken in @(" synthetic-token", "synthetic-token`n", "`t synthetic-token `r`n")) {
        $env:ESOUI_TOKEN = $paddedToken
        $listing = & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action List -Confirm:$false -WarningVariable tokenWarnings -WarningAction SilentlyContinue
        Assert ($listing.id -eq 123) "Surrounding token whitespace must be normalized."
        Assert (@($tokenWarnings).Count -eq 1) "Token normalization must be reported."
    }
    $requests.Clear()
    foreach ($invalidToken in @("synthetic token", "synthetic`ntoken", '"synthetic-token"', "synthetic$([char]0x200B)token")) {
        $env:ESOUI_TOKEN = $invalidToken
        Assert-Fails { & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action List -Confirm:$false } "no request was sent"
    }
    $env:ESOUI_TOKEN = "synthetic `t`n`r`"'$([char]0x200B)token"
    try {
        & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action List -Confirm:$false | Out-Null
        throw "Expected invalid character rejection."
    } catch {
        $message = $_.Exception.Message
        foreach ($expected in @(
            "position 10: U+0020 (SPACE)",
            "position 11: U+0009 (TAB)",
            "position 12: U+000A (LINE FEED)",
            "position 13: U+000D (CARRIAGE RETURN)",
            "position 14: U+0022 (DOUBLE QUOTE)",
            "position 15: U+0027 (SINGLE QUOTE)",
            "position 16: U+200B (Format)"
        )) {
            Assert ($message.Contains($expected)) "Missing invalid-character detail: $expected"
        }
        Assert (-not $message.Contains("synthetic")) "Character diagnostics must not disclose token text."
    }
    Assert ($requests.Count -eq 0) "Invalid token characters must block requests."
    $requests.Clear()
    & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action SaveToken -WhatIf | Out-Null
    $storedTokenPath = Join-Path $fixture "InventoryCompanion\ESOUI-token.clixml"
    Assert (-not (Test-Path -LiteralPath $storedTokenPath)) "WhatIf must not persist a token."
    & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action SaveToken -Confirm:$false | Out-Null
    Assert (Test-Path -LiteralPath $storedTokenPath) "SaveToken must persist the encrypted token."
    Assert (-not (Get-Content -LiteralPath $storedTokenPath -Raw).Contains("synthetic-token")) "Stored token must not contain plaintext."
    $env:ESOUI_TOKEN = $null
    $listing = & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action List -Confirm:$false
    Assert ($listing.id -eq 123 -and $requests.Count -eq 1) "Stored DPAPI token must work without interactive entry."
    $requests.Clear()
    '"not a SecureString"' | Export-Clixml -LiteralPath $storedTokenPath
    Assert-Fails { & $scriptPath -Addon InventoryCompanion -ProfileRoot $profileRoot -Action List -Confirm:$false } "not an encrypted SecureString"
    Assert ($requests.Count -eq 0) "Malformed stored credentials must block requests."
    Assert ((Get-Content -LiteralPath $unrelatedTarget -Raw).Trim() -eq 'unrelated upload fixture' -and
        (Get-FileHash -LiteralPath $unrelatedTarget -Algorithm SHA256).Hash -eq $unrelatedTargetHash) 'Publishing changed an unrelated target.'
    Write-Output "PASS: $($assertions.Passed) ESOUI upload assertions; no network requests or real credentials used."
} finally {
    $env:ESOUI_TOKEN = $originalToken
    $env:LOCALAPPDATA = $originalLocalAppData
    Remove-Item -LiteralPath $fixture -Recurse -Force
}

