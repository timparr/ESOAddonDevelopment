#Requires -Version 7.0
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = "High")]
param(
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$Addon,
    [string]$ProfileRoot,
    [ValidateSet("SaveToken", "List", "Test", "Publish")]
    [string]$Action = "Test",
    [ValidateRange(1, [int]::MaxValue)]
    [int]$Id,
    [ValidatePattern('^\d+\.\d+(?:\.\d+)?$')]
    [string]$Compatible,
    [switch]$AllowDocumentationMismatch,
    [switch]$UseCurl
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot "ReleaseWaiver.ps1")
$profile = Get-AddonProfile -Name $Addon -ProfileRoot $ProfileRoot
$masRoot = [System.IO.Path]::GetFullPath((Split-Path $PSScriptRoot -Parent))
$publishRoot = Join-Path (Join-Path $masRoot $profile.MasAddonFolder) 'Publish'
$tokenPath = Join-Path (Join-Path $env:LOCALAPPDATA $profile.Name) "ESOUI-token.clixml"
$targetId = $profile.ESOUI.AddonId
if ($PSBoundParameters.ContainsKey('Id') -and $Id -ne $targetId) {
    throw "-Id $Id does not match the configured ESOUI target for addon '$Addon'."
}
function Invoke-ESOUI([string]$Endpoint, [hashtable]$Form) {
    if ($UseCurl) {
        if ($Endpoint -ne "list.json" -or $null -ne $Form) {
            throw "-UseCurl is supported only with -Action List for transport diagnosis."
        }
        $curlArguments = @(
            '--silent'
            '--show-error'
            '--header'
            '@-'
            '--max-redirs'
            '0'
            '--write-out'
            "`n%{http_code}"
            'https://api.esoui.com/addons/list.json'
        )
        $output = @("x-api-token: $token" | curl.exe @curlArguments)
        if ($LASTEXITCODE -ne 0) {
            throw "curl failed with exit code $LASTEXITCODE."
        }
        $response = [pscustomobject]@{
            StatusCode = [int]$output[-1]
            Content    = $output[0..($output.Count - 2)] -join "`n"
        }
    }
    else {
        $request = @{
            Uri                = "https://api.esoui.com/addons/$Endpoint"
            Headers            = @{
                "x-api-token" = $token
            }
            MaximumRedirection = 0
            SkipHttpErrorCheck = $true
        }
        if ($null -ne $Form) {
            $request.Method = "Post"
            $request.Form = $Form
        }
        try {
            $response = Invoke-WebRequest @request
        }
        catch {
            throw (
                'ESOUI request failed before a response was received. ' +
                'No automatic retry was made; check ESOUI before retrying a live submission.'
            )
        }
    }
    $expectedStatus = if ($null -eq $Form) {
        200
    }
    else {
        202
    }
    if ([int]$response.StatusCode -ne $expectedStatus) {
        $detail = ([string]$response.Content).Replace($token, "[redacted]")
        $detail = [regex]::Replace($detail, '[\x00-\x1F\x7F]', ' ')
        if ([string]::IsNullOrWhiteSpace($detail)) {
            $detail = "(empty response body)"
        }
        elseif ($detail.Length -gt 2000) {
            $detail = $detail.Substring(0, 2000) + " [truncated]"
        }
        throw (
            "ESOUI $Endpoint returned HTTP $($response.StatusCode), expected $expectedStatus. " +
            "Server response: $detail No automatic retry was made."
        )
    }
    $textReader = [System.IO.StringReader]::new([string]$response.Content)
    $jsonReader = [Newtonsoft.Json.JsonTextReader]::new($textReader)
    $jsonReader.SupportMultipleContent = $true
    try {
        $documents = @(
            while ($jsonReader.Read()) {
                $document = [Newtonsoft.Json.Linq.JToken]::ReadFrom($jsonReader)
                $document.ToString([Newtonsoft.Json.Formatting]::None)
            }
        )
    }
    finally {
        $jsonReader.Close()
        $textReader.Dispose()
    }
    if ($documents.Count -eq 2 -and $Endpoint -in @("updatetest", "update")) {
        $compatibility = @($documents[0] | ConvertFrom-Json)
        if ($Compatible -notin @($compatibility | ForEach-Object {
                    $_.id
                })) {
            throw "ESOUI compatibility must be one of: $($compatibility.id -join ', '). No live submission was made."
        }
        $result = $documents[1] | ConvertFrom-Json
    }
    elseif ($documents.Count -eq 1) {
        $result = $documents[0] | ConvertFrom-Json
    }
    else {
        throw "ESOUI returned an unexpected number of JSON documents: $($documents.Count)."
    }
    if ($null -eq $result) {
        throw "ESOUI returned an empty response."
    }
    if ($null -ne $result.PSObject.Properties["ERROR"]) {
        throw "ESOUI rejected the request: $(([string]$result.ERROR).Replace($token, '[redacted]'))"
    }
    return $result
}
$form = $null
if ($Action -eq 'SaveToken') {
    Assert-AddonProfileCapability $profile 'Publish'
}
if ($UseCurl -and $Action -ne 'List') {
    throw '-UseCurl requires -Action List; it never uploads.'
}
if ($AllowDocumentationMismatch -and $Action -notin @('Test', 'Publish')) {
    throw '-AllowDocumentationMismatch requires -Action Test or Publish.'
}
if ($Action -in @('Test', 'Publish')) {
    Assert-AddonProfileCapability $profile 'Publish'
    if (-not $PSBoundParameters.ContainsKey('Compatible')) {
        throw 'Test and Publish require -Compatible (ESOUI game version, not API number).'
    }
    if ($null -eq $targetId) {
        throw "Addon '$Addon' has no configured ESOUI addon ID."
    }
    $Id = $targetId
    $statePath = Join-Path (Join-Path $publishRoot 'Current release') 'freeze.json'
    if (-not (Test-Path -LiteralPath $statePath -PathType Leaf)) {
        throw "Frozen release metadata not found: $statePath"
    }
    $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
    if ($state.Schema -ne 2 -or $state.Addon -cne $profile.Name -or $state.Version -notmatch '^\d+\.\d+\.\d+$' -or
        $state.ArchiveName -cne "$($profile.Name)-v$($state.Version).zip" -or $state.ArchiveSha256 -notmatch '^[A-Fa-f0-9]{64}$' -or
        $state.RuntimeIdentity -notmatch '^[A-Fa-f0-9]{64}$' -or $state.Records -isnot [array] -or $state.Records.Count -lt 4) {
        throw 'freeze.json has invalid or incomplete Schema 2 metadata.'
    }
    $version = [string]$state.Version
    foreach ($field in @('ReviewedCommit', 'FreezeCommit')) {
        if ([string]$state.$field -notmatch '^[A-Fa-f0-9]{40,64}$') {
            throw "freeze.json has invalid $field."
        }
    }
    $handoff = Join-Path $publishRoot 'Current release'
    $archivePath = Join-Path $handoff $state.ArchiveName
    if (-not (Test-Path -LiteralPath $archivePath -PathType Leaf)) {
        throw "Frozen release ZIP not found: $archivePath"
    }
    if ((Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash -cne $state.ArchiveSha256.ToUpperInvariant()) {
        throw 'Frozen ZIP SHA256 does not match freeze.json.'
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::OpenRead($archivePath)
    $zipDocuments = @{
    }
    try {
        $expected = @{
        }
        foreach ($record in $state.Records) {
            $invalidRecordPath = $record.Path -isnot [string] -or
                [string]::IsNullOrWhiteSpace($record.Path) -or
                $record.Path.StartsWith('/') -or $record.Path -match '(^|/)\.\.(/|$)'
            $invalidRecordHash = $record.Hash -notmatch '^[A-Fa-f0-9]{64}$'
            if ($invalidRecordPath -or $invalidRecordHash) {
                throw 'freeze.json contains an invalid package record.'
            }
            $entryName = "$($profile.Name)/$($record.Path.Replace('\','/'))"
            if ($expected.ContainsKey($entryName)) {
                throw "freeze.json contains duplicate record '$($record.Path)'."
            }
            $expected[$entryName] = $record.Hash.ToUpperInvariant()
        }
        foreach ($entry in $archive.Entries) {
            if (-not $expected.ContainsKey($entry.FullName)) {
                throw "Unexpected ZIP entry: '$($entry.FullName)'."
            }
            $stream = $entry.Open()
            $memory = [System.IO.MemoryStream]::new()
            try {
                $stream.CopyTo($memory)
                $bytes = $memory.ToArray()
            }
            finally {
                $stream.Dispose()
                $memory.Dispose()
            }
            $hash = Get-FileSha256 $bytes
            if ($hash -cne $expected[$entry.FullName]) {
                throw "ZIP entry differs from freeze.json record: '$($entry.FullName)'."
            }
            $expected.Remove($entry.FullName)
            $requiredDocumentEntries = @(
                "$($profile.Name)/ReadMe.bbcode",
                "$($profile.Name)/Changelog.bbcode",
                "$($profile.Name)/ReleaseReview.md"
            )
            if ($entry.FullName -in $requiredDocumentEntries) {
                $zipDocuments[(Split-Path $entry.FullName -Leaf)] = $bytes
            }
        }
        if ($expected.Count -gt 0) {
            throw "Frozen ZIP is missing entries: $($expected.Keys -join ', ')"
        }
    }
    finally {
        $archive.Dispose()
    }
    foreach ($required in @('ReadMe.bbcode', 'Changelog.bbcode', 'ReleaseReview.md')) {
        if (-not $zipDocuments.ContainsKey($required)) {
            throw "Frozen ZIP is missing $required."
        }
    }
    $review = [Text.Encoding]::UTF8.GetString($zipDocuments['ReleaseReview.md'])
    if ($state.ReleaseMode -eq 'Hotfix') {
        Assert-HotfixReleaseWaiver $review $state.Version 'Publish' $profile
        Assert-HotfixRuntimeIdentity $review $profile
        if ($review -notmatch "(?m)^UAT runtime identity: $([regex]::Escape($state.RuntimeIdentity))\s*$") {
            throw 'Hotfix waiver runtime identity does not match freeze.json.'
        }
    }
    elseif ($state.ReleaseMode -eq 'Review') {
        $hasApprovedStatus = $review -match '(?m)^Status: \[Approved for Release\]\s*$'
        $hasMatchingVersion = $review -match "(?m)^Release version: $([regex]::Escape($state.Version))\s*$"
        $hasReviewedCommit = $review -match "(?m)^Release commit: $([regex]::Escape([string]$state.ReviewedCommit))\s*$"
        if (-not $hasApprovedStatus -or -not $hasMatchingVersion -or -not $hasReviewedCommit) {
            throw 'Frozen review must approve this version and identify its reviewed release commit.'
        }
        if ($review -notmatch "(?m)^- UAT: PASS; runtime identity: $([regex]::Escape([string]$state.RuntimeIdentity));") {
            throw 'Frozen review runtime identity does not match freeze.json.'
        }
    }
    else {
        throw "Unsupported ReleaseMode '$($state.ReleaseMode)'."
    }
    $docs = @{
    }
    foreach ($name in @('ReadMe.bbcode', 'Changelog.bbcode')) {
        $checkoutPath = Join-Path $profile.CheckoutPath $name
        if (-not (Test-Path -LiteralPath $checkoutPath -PathType Leaf)) {
            throw "Checkout documentation not found: $checkoutPath"
        }
        $currentBytes = [IO.File]::ReadAllBytes($checkoutPath)
        if ((Get-FileSha256 $currentBytes) -ne (Get-FileSha256 $zipDocuments[$name])) {
            if (-not $AllowDocumentationMismatch) {
                throw "Checkout documentation differs from frozen ZIP: $name"
            }
            $docs[$name] = [Text.Encoding]::UTF8.GetString($currentBytes)
            Write-Warning "Allowing documentation mismatch for $name; uploading checkout-root documentation. Frozen ZIP is unchanged."
        }
        else {
            $docs[$name] = [Text.Encoding]::UTF8.GetString($zipDocuments[$name])
        }
    }
    $form = @{
        id          = [string]$Id
        version     = [string]$state.Version
        compatible  = $Compatible
        description = $docs['ReadMe.bbcode']
        changelog   = $docs['Changelog.bbcode']
        updatefile  = Get-Item -LiteralPath $archivePath
    }
    Write-Output "Package: $($form.updatefile.FullName)"
    Write-Output "Version: $($state.Version); ESOUI ID: $Id; compatible: $Compatible"
    Write-Output "ZIP SHA256: $((Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash)"
}
$target = switch ($Action) {
    "SaveToken" {
        $tokenPath
    }
    "List" {
        "ESOUI addon list"
    }
    default {
        "ESOUI addon $Id, version $version"
    }
}
$operation = switch ($Action) {
    "SaveToken" {
        "Store the API token encrypted for this Windows user on this machine"
    }
    "List" {
        "Read authorized addon IDs"
    }
    "Test" {
        "Upload ZIP, description and changelog to the non-saving test endpoint"
    }
    "Publish" {
        "Test, then submit a LIVE update with ZIP, description and changelog"
    }
}
if (-not $PSCmdlet.ShouldProcess($target, $operation)) {
    return
}
$token = $env:ESOUI_TOKEN
try {
    if ($Action -eq "SaveToken" -and -not $IsWindows) {
        throw "Encrypted token storage requires Windows DPAPI."
    }
    if ($Action -eq "SaveToken" -or [string]::IsNullOrWhiteSpace($token)) {
        if ($Action -ne "SaveToken" -and (Test-Path -LiteralPath $tokenPath -PathType Leaf)) {
            if (-not $IsWindows) {
                throw "The stored API token requires Windows DPAPI."
            }
            $secureToken = Import-Clixml -LiteralPath $tokenPath
            if ($secureToken -isnot [System.Security.SecureString]) {
                throw "The stored API token is not an encrypted SecureString. Run -Action SaveToken to replace it."
            }
        }
        else {
            $secureToken = Read-Host "ESOUI API token (hidden; paste with Ctrl+Shift+V)" -AsSecureString
        }
        try {
            $token = [System.Net.NetworkCredential]::new("", $secureToken).Password
        }
        finally {
            $secureToken.Dispose()
        }
    }
    if ([string]::IsNullOrWhiteSpace($token)) {
        throw "An ESOUI API token is required."
    }
    $trimmedToken = $token.Trim()
    if ($trimmedToken -ne $token) {
        Write-Warning "Removed surrounding whitespace from the API token."
        $token = $trimmedToken
    }
    $invalidCharacters = @(
        for ($index = 0; $index -lt $token.Length; $index++) {
            $character = $token[$index]
            if ([char]::IsWhiteSpace($character) -or [int]$character -lt 0x21 -or
                [int]$character -gt 0x7E -or $character -eq '"' -or $character -eq "'") {
                $kind = switch ([int]$character) {
                    0x09 {
                        "TAB"
                    }
                    0x0A {
                        "LINE FEED"
                    }
                    0x0D {
                        "CARRIAGE RETURN"
                    }
                    0x20 {
                        "SPACE"
                    }
                    0x22 {
                        "DOUBLE QUOTE"
                    }
                    0x27 {
                        "SINGLE QUOTE"
                    }
                    default {
                        [char]::GetUnicodeCategory($character).ToString()
                    }
                }
                "position $($index + 1): U+$('{0:X4}' -f [int]$character) ($kind)"
            }
        }
    )
    if ($invalidCharacters.Count -gt 0) {
        throw (
            "Invalid token characters (1-based UTF-16 positions after trimming): $($invalidCharacters -join '; '). " +
            'Copy only the token value; no request was sent.'
        )
    }
    if ($Action -eq "SaveToken") {
        $secureToken = ConvertTo-SecureString -String $token -AsPlainText -Force
        try {
            $null = New-Item -ItemType Directory -Path (Split-Path $tokenPath -Parent) -Force
            $secureToken | Export-Clixml -LiteralPath $tokenPath
        }
        finally {
            $secureToken.Dispose()
        }
        Write-Output "API token stored with Windows DPAPI encryption at $tokenPath. No request was sent."
        return
    }
    if ($Action -eq "List") {
        Invoke-ESOUI "list.json" $null
        return
    }
    $null = Invoke-ESOUI "updatetest" $form
    Write-Output "ESOUI accepted the test upload; no listing changes were saved."
    if ($Action -eq "Publish") {
        $null = Invoke-ESOUI "update" $form
        Write-Output "ESOUI accepted the live update. Verify the public listing before confirming publication."
    }
}
finally {
    $token = $null
    $trimmedToken = $null
}
