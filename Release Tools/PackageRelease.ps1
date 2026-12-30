#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$Addon, [string]$ProfileRoot,
    [ValidateSet('Backup', 'Check', 'RuntimeIdentity', 'Freeze', 'Discard', 'Advance')][string]$Action = 'Backup',
    [string]$GameSource = 'C:\git\EsoUi\esoui'
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'ReleaseWaiver.ps1')
$profile = Get-AddonProfile -Name $Addon -ProfileRoot $ProfileRoot
$masRoot = [IO.Path]::GetFullPath((Split-Path $PSScriptRoot -Parent))
$addonRoot = $profile.CheckoutPath
$manifestPath = Join-Path $addonRoot $profile.ManifestFileName
$initPath = Join-Path $addonRoot $profile.InitPath
$masAddonRoot = Join-Path $masRoot $profile.MasAddonFolder
$publishRoot = Join-Path $masAddonRoot 'Publish'
$currentReleaseRoot = Join-Path $publishRoot 'Current release'
$statePath = Join-Path $currentReleaseRoot 'freeze.json'
$sourceDocumentRoot = Join-Path $addonRoot 'Project\Publishing\Source Documents'
$readmePath = Join-Path $addonRoot 'ReadMe.bbcode'
$changelogPath = Join-Path $addonRoot 'Changelog.bbcode'
$reviewPath = Join-Path $addonRoot 'ReleaseReview.md'
function Invoke-Git([string[]]$Arguments) {
    $result = @(& git -C $addonRoot @Arguments 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "git $($Arguments -join ' ') failed: $($result -join "`n")"
    }
    return ($result -join "`n").TrimEnd("`r", "`n")
}
function Get-GitBytes([string[]]$Arguments) {
    $psi = [Diagnostics.ProcessStartInfo]::new()
    $psi.FileName = 'git'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.ArgumentList.Add('-C')
    $psi.ArgumentList.Add($addonRoot)
    foreach ($arg in $Arguments) {
        $psi.ArgumentList.Add($arg)
    }
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $psi
    $null = $process.Start()
    $memoryStream = [IO.MemoryStream]::new()
    $process.StandardOutput.BaseStream.CopyTo($memoryStream)
    $err = $process.StandardError.ReadToEnd()
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) {
        $memoryStream.Dispose()
        throw "git $($Arguments -join ' ') failed: $err"
    }
    $outputBytes = $memoryStream.ToArray()
    $memoryStream.Dispose()
    $process.Dispose()
    return , $outputBytes
}
function Assert-GitCheckout {
    if (-not(Test-Path -LiteralPath $addonRoot -PathType Container) -or (Invoke-Git @('rev-parse', '--is-inside-work-tree')) -cne 'true') {
        throw "Checkout is not a git repository: $addonRoot"
    }
}
function Get-ManifestPaths {
    if (-not(Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "Manifest not found: $manifestPath"
    }
    $text = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($manifestPath))
    $prefix = [IO.Path]::GetFullPath($addonRoot).TrimEnd('\') + '\'
    $paths = [Collections.Generic.List[string]]::new()
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $null = $seen.Add([IO.Path]::GetFullPath($manifestPath))
    foreach ($line in ($text -split '\r?\n')) {
        $rel = $line.Trim().Replace('/', '\')
        if (Test-ManifestIgnoredLine $rel) {
            continue
        }
        if ([IO.Path]::IsPathRooted($rel)) {
            throw "Manifest entry must stay inside the add-on folder: $rel"
        }
        $full = [IO.Path]::GetFullPath((Join-Path $addonRoot $rel))
        if (-not $full.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Manifest entry must stay inside the add-on folder: $rel"
        }
        if (-not $seen.Add($full)) {
            throw "Duplicate manifest entry: $rel"
        }
        if (-not(Test-Path -LiteralPath $full -PathType Leaf)) {
            throw "Manifest-listed file does not exist: $rel"
        }
        $paths.Add($rel)
    }
    $initFull = [IO.Path]::GetFullPath((Join-Path $addonRoot $profile.InitPath))
    if (-not $seen.Contains($initFull)) {
        throw "Manifest must list $($profile.InitPath)."
    }
    return , $paths.ToArray()
}
function Get-Record([string]$file, [string]$relative) {
    if (-not(Test-Path -LiteralPath $file -PathType Leaf)) {
        throw "Required release file is missing: $file"
    }
    [pscustomobject]@{
        Path =$relative.Replace('\', '/')
        Hash =(Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
    }
}
function Get-EncodedVersion([string]$version) {
    $versionMatch = [regex]::Match($version, '^(\d+)\.(\d+)(?:\.(\d+))?$')
    if (!$versionMatch.Success) {
        throw 'Expected major.minor.patch version (legacy major.minor is accepted as patch zero).'
    }
    $major = [long]$versionMatch.Groups[1].Value
    $minor = [long]$versionMatch.Groups[2].Value
    $patch = if ($versionMatch.Groups[3].Success) {
        [long]$versionMatch.Groups[3].Value
    }
    else {
        0
    }
    if ($major -gt 214748 -or $minor -gt 99 -or $patch -gt 99) {
        throw 'AddOnVersion components are out of range.'
    }
    $addonVersion = $major * 10000 + $minor * 100 + $patch
    if ($addonVersion -lt 1 -or $addonVersion -gt [int]::MaxValue) {
        throw 'AddOnVersion must be positive 32-bit integer.'
    }
    return [int]$addonVersion
}
function Get-CheckoutVersion {
    $manifest = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($manifestPath))
    $versionMatch = [regex]::Matches($manifest, '(?m)^## Version: (\d+\.\d+(?:\.\d+)?)\s*$')
    if ($versionMatch.Count -ne 1) {
        throw 'Manifest must contain exactly one ## Version (x.y.z or legacy x.y).'
    }
    $version = $versionMatch[0].Groups[1].Value
    $encoded = Get-EncodedVersion $version
    $addonVersionMatches = [regex]::Matches($manifest, '(?m)^## AddOnVersion: (\d+)\s*$')
    if ($addonVersionMatches.Count -ne 1 -or [int]$addonVersionMatches[0].Groups[1].Value -ne $encoded) {
        throw "Manifest AddOnVersion must equal $encoded for Version $version."
    }
    $init = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($initPath))
    $initVersionDeclarations = [regex]::Matches($init, '(?m)^    Version = "[^"]+",\s*$')
    $matchingInitVersion = [regex]::Matches(
        $init,
        "(?m)^    Version = `"$([regex]::Escape($version))`",\s*$"
    )
    if ($initVersionDeclarations.Count -ne 1 -or $matchingInitVersion.Count -ne 1) {
        throw "Init Version must exactly match manifest Version $version."
    }
    return $version
}
function Assert-ReleaseNaming([string[]]$paths) {
    if ((Split-Path $addonRoot -Leaf) -cne $profile.Name -or $profile.ManifestFileName -cne "$($profile.Name).txt") {
        throw 'Freeze requires release-named checkout and manifest.'
    }
    $manifestText = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($manifestPath))
    $expected = '(?m)^## Title: ' + [regex]::Escape($profile.ManifestIdentity.Title) + '(?: - [^\r\n]+)?\s*$'
    $saved = '## SavedVariables: ' + (@($profile.ManifestIdentity.SavedVariables) -join ' ')
    $titleLines = [regex]::Matches($manifestText, '(?m)^## Title: [^\r\n]+\s*$')
    $titleMatchesProfile = $manifestText -match $expected
    $savedVariableLines = [regex]::Matches($manifestText, '(?m)^## SavedVariables: [^\r\n]*\s*$')
    $savedVariablesMatchProfile = [regex]::Matches(
        $manifestText,
        '(?m)^' + [regex]::Escape($saved) + '\s*$'
    )
    if ($titleLines.Count -ne 1 -or -not $titleMatchesProfile -or
        $savedVariableLines.Count -ne 1 -or $savedVariablesMatchProfile.Count -ne 1) {
        throw 'Manifest Title or SavedVariables identity does not match the profile.'
    }
    $initText = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($initPath))
    $releaseIdentifiers = @(
        @{
            Key = 'Name'
            Value = $profile.RuntimeIdentity.Name
        }
        @{
            Key = 'SettingsName'
            Value = $profile.RuntimeIdentity.SettingsName
        }
    )
    if ($null -eq $profile.RuntimeIdentity.SettingsName) {
        if ($initText -match '(?m)^[ \t]*SettingsName[ \t]*=') {
            throw 'Init must not assign SettingsName: the profile says that the addon has no settings.'
        }
        $releaseIdentifiers = @($releaseIdentifiers | Where-Object { $_.Key -ne 'SettingsName' })
    }
    foreach ($identifier in $releaseIdentifiers) {
        $line = "    $($identifier.Key) = `"$($identifier.Value)`","
        $assignmentCount = [regex]::Matches(
            $initText,
            "(?m)^[ `t]*$($identifier.Key)[ `t]*="
        ).Count
        $exactAssignmentCount = [regex]::Matches(
            $initText,
            '(?m)^' + [regex]::Escape($line) + '\s*$'
        ).Count
        if ($assignmentCount -ne 1 -or $exactAssignmentCount -ne 1) {
            throw "Init must contain exactly one release identity assignment: $line"
        }
    }
    if ($paths -notcontains $profile.InitPath) {
        throw "Manifest must list InitPath $($profile.InitPath)."
    }
}
function Assert-Nonempty([string]$path) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required nonempty release file is missing: $path"
    }
    $file = Get-Item -LiteralPath $path
    $content = [IO.File]::ReadAllText($path)
    if ($file.Length -eq 0 -or [string]::IsNullOrWhiteSpace($content)) {
        throw "Required nonempty release file is missing: $path"
    }
}
function Get-ReviewRowNames([string]$content) {
    # The first column of the checks and documentation tables, without their headings.
    foreach ($section in @('Checks performed and results', 'Documentation review')) {
        $body = [regex]::Match($content, "(?ms)^### $section\s*\r?\n(?<body>.*?)(?=^### |\z)").Groups['body'].Value
        foreach ($row in [regex]::Matches($body, '(?m)^\| (?<name>\*\*.+?|`Project/Publishing/.+?) \|')) {
            $row.Groups['name'].Value.Trim()
        }
    }
}
function Assert-ReviewHasTemplateRows([string]$content) {
    $template = [IO.File]::ReadAllText((Join-Path $masRoot 'Processes\Templates\ReleaseReview.md'))
    $expected = @(Get-ReviewRowNames $template)
    if ($expected.Count -eq 0) {
        throw 'The release review template has no checks.'
    }
    $present = @(Get-ReviewRowNames $content)
    $missing = @($expected | Where-Object { $present -cnotcontains $_ })
    if ($missing.Count) {
        throw "Release review lacks $($missing.Count) of the template's $($expected.Count) rows. Copy them unchanged from the template:`n$($missing -join "`n")"
    }
}
function Assert-EsouiRules {
    $output = @(& python (Join-Path $PSScriptRoot 'Check-EsouiRules.py') $addonRoot --manifest $manifestPath --review $reviewPath --game $GameSource 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "ESOUI rules check failed:`n$($output -join "`n")"
    }
    return $output
}
function Assert-Review([string]$content, [string]$version) {
    if ($content -notmatch '(?m)^Status: \[Not Approved\]\s*$') {
        throw 'Release review Status must be [Not Approved] before Freeze.'
    }
    if ($content -notmatch "(?m)^Release version: $([regex]::Escape($version))\s*$") {
        throw "Release review version must match $version."
    }
    if ($content -notmatch '(?m)^Release commit: <filled at freeze>\s*$') {
        throw 'Release review must contain Release commit placeholder.'
    }
    $requiredSections = @(
        'Checks performed and results', 'Test results', 'Summary', 'Findings',
        'Pending items', 'Documentation review', 'Version recommendation', 'Changes reviewed'
    )
    foreach ($section in $requiredSections) {
        if ($content -notmatch "(?m)^### $([regex]::Escape($section))\s*$") {
            throw "Release review is incomplete: $section."
        }
    }
    if ($content -notmatch '(?m)^- UAT: PASS; runtime identity: [A-Fa-f0-9]{64}; .+\S\s*$') {
        throw 'Release review must record passing UAT, runtime identity, and observations.'
    }
    $syntheticRateMatch = [regex]::Match($content, '(?m)^- (\d+)/(\d+) synthetic tests passed\s*$')
    if (!$syntheticRateMatch.Success) {
        throw 'Release review needs a valid synthetic test rate.'
    }
    $syntheticPassed = [decimal]$syntheticRateMatch.Groups[1].Value
    $syntheticTotal = [decimal]$syntheticRateMatch.Groups[2].Value
    if ($syntheticTotal -lt 1 -or $syntheticPassed -gt $syntheticTotal) {
        throw 'Release review needs a valid synthetic test rate.'
    }
    $userTestRateMatch = [regex]::Match($content, '(?m)^- (\d+)/(\d+) user driven unit tests passed\s*$')
    $accepted = $content -match '(?m)^- \*\*F-\d+ — ACCEPTED BY AUTHOR\.\*\* @Tim-P accepted for .+ \[user-tests \d+/\d+\]:'
    if (-not $userTestRateMatch.Success) {
        if (-not $accepted) {
            throw 'User-driven tests must all pass or be author-accepted.'
        }
    }
    else {
        $userTestsPassed = [decimal]$userTestRateMatch.Groups[1].Value
        $userTestsTotal = [decimal]$userTestRateMatch.Groups[2].Value
        if ($userTestsTotal -lt 1 -or $userTestsPassed -gt $userTestsTotal) {
            throw 'User-driven tests must all pass or be author-accepted.'
        }
        if ($userTestsPassed -ne $userTestsTotal -and -not $accepted) {
            throw 'User-driven tests must all pass or be author-accepted.'
        }
    }
    Assert-ReviewHasTemplateRows $content
    if ($content -match '(?m)^- Release candidate verification:') {
        throw 'Review must not require release-candidate verification.'
    }
    $checks = [regex]::Match($content, '(?ms)^### Checks performed and results\s*\r?\n(?<body>.*?)(?=^### |\z)')
    $rows = @($checks.Groups['body'].Value -split '\r?\n' | Where-Object {
            $_ -match '^\| .+ \|$' -and $_ -notmatch '^\|[-| ]+\|$'
        })
    $marks = @(
        'Confirm the intended top-level add-on folder(s)',
        'Exclude executables unless a documented ESOUI exception permits them',
        'Required upload files are the ReadMe, Changelog, and ZIP file'
    )
    $pending = 0
    foreach ($row in $rows | Select-Object -Skip 1) {
        $checkColumns = @($row.Trim('|').Split('|') | ForEach-Object {
                $_.Trim()
            })
        if ($checkColumns.Count -ne 3) {
            throw "Malformed review check: $row"
        }
        if ($checkColumns[2] -match '^(FAIL|UNRESOLVED)(?:\s|:|$)') {
            throw "Review has failed/unresolved check: $row"
        }
        if ($checkColumns[2] -match '^PENDING(?:\s|:|$)') {
            $pending++
        }
        elseif ($checkColumns[2] -notmatch '^(PASS|N/A|ACCEPTED F-\d+:|Certified by @Tim-P$|See documentation review$)') {
            throw "Review check is incomplete: $row"
        }
    }
    if ($pending -ne 3) {
        throw 'Only the three package checks may remain pending before Freeze.'
    }
    foreach ($mark in $marks) {
        $packageRows = @($rows | Where-Object {
                $_.Contains($mark)
            })
        if ($packageRows.Count -ne 1 -or $packageRows[0] -notmatch '\| PENDING(?:\s|:|\|)') {
            throw "Package check must be pending: $mark"
        }
    }
    $pendingItemsMatch = [regex]::Match($content, '(?ms)^### Pending items\s*\r?\n(?<body>.*?)(?=^### |\z)')
    $items = @($pendingItemsMatch.Groups['body'].Value -split '\r?\n' | Where-Object {
            $_ -match '^- ' -and $_ -ne '- None.'
        })
    if ($items.Count -ne 3 -or @($items | Where-Object {
                $_ -notmatch '^- Package and installation \('
            }).Count) {
        throw 'Only three package-verification items may be pending.'
    }
    foreach ($section in @('Summary', 'Findings', 'Changes reviewed', 'Version recommendation')) {
        $sectionPattern = "(?ms)^### $([regex]::Escape($section))\s*\r?\n(?<body>.*?)(?=^### |\z)"
        $sectionBody = [regex]::Match($content, $sectionPattern).Groups['body'].Value
        if ([string]::IsNullOrWhiteSpace($sectionBody) -or $sectionBody -match '<(?:Brief|Finding|List|Recommend)') {
            throw "Release review section is incomplete: $section"
        }
    }
    foreach ($row in [regex]::Matches($content, '(?m)^\| `Project/Publishing/Source Documents/[^|]+` \|[^\r\n]+\|[^\r\n]+\|$')) {
        if ($row.Value -notmatch '\| PASS(?:\s|:|\|)') {
            throw "Documentation review row must pass: $($row.Value)"
        }
    }
}
function Complete-PackageReview([string]$content, [string]$commit) {
    $results = @(@{
            M ='Confirm the intended top-level add-on folder(s)'
            R ="PASS: Freeze verified the single $($profile.Name)/ folder and required runtime files."
        }, @{
            M ='Exclude executables unless a documented ESOUI exception permits them'
            R ='PASS: Freeze verified hidden paths, version-control files, executables, scripts, and unrelated files are absent.'
        }, @{
            M ='Required upload files are the ReadMe, Changelog, and ZIP file'
            R ='PASS: Freeze verified ReadMe.bbcode, Changelog.bbcode, and ReleaseReview.md are present and byte-verified.'
        })
    $nl = if ($content.Contains("`r`n")) {
        "`r`n"
    }
    else {
        "`n"
    }
    $lines = $content -split '\r?\n'
    foreach ($packageCheck in $results) {
        $found = 0
        for ($lineIndex = 0; $lineIndex -lt $lines.Count; $lineIndex++) {
            if ($lines[$lineIndex].StartsWith('| ') -and $lines[$lineIndex].Contains($packageCheck.M)) {
                $checkColumns = @($lines[$lineIndex].Trim('|').Split('|') | ForEach-Object {
                        $_.Trim()
                    })
                if ($checkColumns.Count -ne 3 -or $checkColumns[2] -notmatch '^PENDING(?:\s|:|$)') {
                    throw "Cannot complete package check $($packageCheck.M)."
                }
                $lines[$lineIndex] = "| $($checkColumns[0]) | $($checkColumns[1]) | $($packageCheck.R) |"
                $found++
            }
        }
        if ($found -ne 1) {
            throw "Expected one package check: $($packageCheck.M)"
        }
    }
    $done = $lines -join $nl
    $done = [regex]::Replace($done, '(?m)^Status: \[Not Approved\]\s*$', 'Status: [Approved for Release]')
    $done = [regex]::Replace($done, '(?m)^Release commit: <filled at freeze>\s*$', "Release commit: $commit")
    $done = [regex]::Replace($done, '(?ms)(^### Pending items\s*\r?\n).*?(?=^### |\z)', ('$1' + $nl + '- None.' + $nl))
    $syntheticRateMatch = [regex]::Match($done, '(?ms)^### Summary\s*\r?\n(?<body>.*?)(?=^### |\z)')
    if (!$syntheticRateMatch.Success) {
        throw 'Release review Summary section missing.'
    }
    if ($syntheticRateMatch.Groups['body'].Value -notmatch 'Final package verification passed\.') {
        $summaryInsertionIndex = $syntheticRateMatch.Groups['body'].Index +
            $syntheticRateMatch.Groups['body'].Length
        $done = $done.Insert($summaryInsertionIndex, ($nl + 'Final package verification passed.'))
    }
    return $done
}
function Assert-PackagePaths([string[]]$paths) {
    $bad = @('.exe', '.dll', '.com', '.bat', '.cmd', '.ps1', '.psm1', '.py', '.sh', '.vbs', '.js', '.jar', '.msi')
    foreach ($packagePath in $paths) {
        $parts = $packagePath.Replace('\', '/').Split('/')
        if ($parts | Where-Object {
                $_.StartsWith('.') -or $_ -eq '.git'
            }) {
            throw "Package contains hidden or version-control path: $packagePath"
        }
        if ([IO.Path]::GetExtension($packagePath).ToLowerInvariant() -in $bad) {
            throw "Package contains prohibited executable or script: $packagePath"
        }
    }
    foreach ($packagePath in @('ReadMe.bbcode', 'Changelog.bbcode', 'ReleaseReview.md')) {
        if ($paths -cnotcontains $packagePath) {
            throw "Package is missing required file $packagePath."
        }
    }
}
function Assert-ZipMatchesRecords([string]$zip, [object[]]$records) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $expected = @{
    }
    foreach ($record in $records) {
        $entry = "$($profile.Name)/$($record.Path)"
        if ($expected.ContainsKey($entry)) {
            throw "Duplicate package path: $entry"
        }
        $expected[$entry] = $record.Hash
    }
    $archive = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        foreach ($archiveEntry in $archive.Entries) {
            if (!$expected.ContainsKey($archiveEntry.FullName)) {
                throw "Unexpected or duplicate ZIP entry: $($archiveEntry.FullName)"
            }
            $stream = $archiveEntry.Open()
            $sha = [Security.Cryptography.SHA256]::Create()
            try {
                $hash = [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '')
            }
            finally {
                $sha.Dispose()
                $stream.Dispose()
            }
            if ($hash -ne $expected[$archiveEntry.FullName]) {
                throw "ZIP file differs from verified package: $($archiveEntry.FullName)"
            }
            $expected.Remove($archiveEntry.FullName)
        }
        if ($expected.Count) {
            throw "ZIP missing files: $($expected.Keys -join ', ')"
        }
    }
    finally {
        $archive.Dispose()
    }
}
function Get-FreezeState {
    if (!(Test-Path -LiteralPath $statePath -PathType Leaf)) {
        throw "Freeze state not found: $statePath"
    }
    $freezeState = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
    $validVersion = $freezeState.Version -match '^\d+\.\d+\.\d+$'
    $expectedArchiveName = "$($profile.Name)-v$($freezeState.Version).zip"
    $validReleaseMode = $freezeState.ReleaseMode -in @('Review', 'Hotfix')
    $validArchiveHash = $freezeState.ArchiveSha256 -match '^[A-Fa-f0-9]{64}$'
    $validRuntimeIdentity = $freezeState.RuntimeIdentity -match '^[A-Fa-f0-9]{64}$'
    $validReviewedCommit = $freezeState.ReviewedCommit -match '^[A-Fa-f0-9]{40,64}$'
    $validFreezeCommit = $freezeState.FreezeCommit -match '^[A-Fa-f0-9]{40,64}$'
    if ($freezeState.Schema -ne 2 -or $freezeState.Addon -cne $profile.Name -or -not $validVersion -or
        $freezeState.ArchiveName -cne $expectedArchiveName -or -not $validReleaseMode -or
        -not $validArchiveHash -or -not $validRuntimeIdentity -or
        -not $validReviewedCommit -or -not $validFreezeCommit -or
        $freezeState.Records -isnot [array] -or $freezeState.Records.Count -lt 4) {
        throw 'Freeze state has invalid or incomplete metadata.'
    }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($record in $freezeState.Records) {
        $path = [string]$record.Path
        $invalidPath = [string]::IsNullOrWhiteSpace($path) -or $path.StartsWith('/') -or
            $path -match '(^|[\\/])\.\.?([\\/]|$)' -or $path -match '(^|[\\/])\.git([\\/]|$)'
        $invalidHash = $record.Hash -notmatch '^[A-Fa-f0-9]{64}$'
        if ($invalidPath -or $invalidHash -or -not $seen.Add($path)) {
            throw 'Freeze state contains an invalid package record.'
        }
    }
    return $freezeState
}
function Backup-SavedVariables {
    $live = Split-Path (Split-Path $addonRoot -Parent) -Parent
    $source = Join-Path $live "SavedVariables\$(Split-Path $addonRoot -Leaf).lua"
    if (!(Test-Path -LiteralPath $source -PathType Leaf)) {
        Write-Warning "SavedVariables file not found: $source; no backup was created."
        return
    }
    $dir = Join-Path $masAddonRoot 'Saved Variable Backups'
    $null = New-Item -ItemType Directory -Path $dir -Force
    $stamp = [datetime]::UtcNow.ToString("yyyyMMdd-HHmmssfff'Z'")
    $dest = Join-Path $dir "$(Split-Path $addonRoot -Leaf)-$stamp.lua"
    Copy-Item -LiteralPath $source -Destination $dest
    $sourceHash = (Get-FileHash $source -Algorithm SHA256).Hash
    $sectionBody = (Get-FileHash $dest -Algorithm SHA256).Hash
    if ($sourceHash -ne $sectionBody) {
        throw "SavedVariables backup verification failed: $dest"
    }
    Write-Output "SavedVariables source: $source"
    Write-Output "SavedVariables backup: $dest"
    Write-Output "SavedVariables backup SHA256: $sectionBody"
    Write-Output 'Backup is the last-on-disk snapshot. Log out to the character screen before restoring it.'
}
function Set-DevelopmentVersion([string]$version) {
    $encoded = Get-EncodedVersion $version
    $manifestText = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($manifestPath))
    $initText = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($initPath))
    $versionDeclarationCount = [regex]::Matches($manifestText, '(?m)^## Version: [^\r\n]*').Count
    $addonVersionDeclarationCount = [regex]::Matches($manifestText, '(?m)^## AddOnVersion: [^\r\n]*').Count
    $initVersionDeclarationCount = [regex]::Matches($initText, '(?m)^    Version = .+,\s*$').Count
    if ($versionDeclarationCount -ne 1 -or $addonVersionDeclarationCount -ne 1 -or
        $initVersionDeclarationCount -ne 1) {
        throw 'Cannot advance: version declarations must be unique.'
    }
    $updatedManifest = [regex]::Replace($manifestText, '(?m)^## Version: [^\r\n]*', "## Version: $version")
    $updatedManifest = [regex]::Replace($updatedManifest, '(?m)^## AddOnVersion: [^\r\n]*', "## AddOnVersion: $encoded")
    $updatedInit = [regex]::Replace($initText, '(?m)^    Version = [^\r\n]*', "    Version = `"$version`",")
    if ($updatedManifest -ceq $manifestText -or $updatedInit -ceq $initText) {
        throw 'Advance did not change version files.'
    }
    [IO.File]::WriteAllText($manifestPath, $updatedManifest, [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText($initPath, $updatedInit, [Text.UTF8Encoding]::new($false))
}
if ($Action -eq 'Backup') {
    Backup-SavedVariables
    return
}
if (!(Test-Path -LiteralPath $addonRoot -PathType Container)) {
    throw "Checkout does not exist: $addonRoot"
}
Assert-GitCheckout
if ($Action -eq 'Check') {
    Assert-EsouiRules
    return
}
if ($Action -eq 'RuntimeIdentity') {
    $paths = Get-ManifestPaths
    $status = Invoke-Git (@('status', '--porcelain', '--untracked-files=all', '--') + @($profile.ManifestFileName) + $paths)
    if (![string]::IsNullOrWhiteSpace($status)) {
        throw "Manifest-listed runtime files have uncommitted or untracked changes:`n$status"
    }
    Write-Output "Runtime identity: $(Get-RuntimeIdentity $profile)"
    return
}
if ($Action -eq 'Freeze') {
    Assert-AddonProfileCapability $profile 'PackageRelease'
    $workStatus = Invoke-Git @('status', '--porcelain', '--untracked-files=all')
    if (![string]::IsNullOrWhiteSpace($workStatus)) {
        throw "Freeze requires a completely clean working tree:`n$workStatus"
    }
    $reviewedCommit = Invoke-Git @('rev-parse', 'HEAD')
    $runtimePaths = Get-ManifestPaths
    if ((Split-Path $addonRoot -Leaf) -cne $profile.Name -or $profile.ManifestFileName -cne "$($profile.Name).txt") {
        throw 'Freeze requires release-named checkout and manifest.'
    }
    $version = Get-CheckoutVersion
    Assert-ReleaseNaming $runtimePaths
    $sourcePaths = @('ReadMe-Header.bbcode', 'ReadMe-Body.bbcode', 'Changelog.bbcode')
    foreach ($packagePath in @($readmePath, $changelogPath, $reviewPath) + @($sourcePaths | ForEach-Object {
                Join-Path $sourceDocumentRoot $_
            })) {
        Assert-Nonempty $packagePath
    }
    $sourceChange = [IO.File]::ReadAllBytes((Join-Path $sourceDocumentRoot 'Changelog.bbcode'))
    $rootChange = [IO.File]::ReadAllBytes($changelogPath)
    if ([Convert]::ToBase64String($sourceChange) -cne [Convert]::ToBase64String($rootChange)) {
        throw 'Root Changelog.bbcode must be byte-identical to source Changelog.bbcode.'
    }
    $original = [IO.File]::ReadAllBytes($reviewPath)
    $review = [Text.Encoding]::UTF8.GetString($original)
    $hotfix = Test-HotfixReleaseWaiver $review
    if ($hotfix) {
        Assert-HotfixReleaseWaiver $review $version 'Freeze' $profile
    }
    else {
        Assert-Review $review $version
    }
    $runtimeIdentity = Get-RuntimeIdentity $profile
    if ($hotfix) {
        Assert-HotfixRuntimeIdentity $review $profile
    }
    else {
        $reported = [regex]::Match($review, '(?m)^- UAT: PASS; runtime identity: ([A-Fa-f0-9]{64});').Groups[1].Value.ToUpperInvariant()
        if ($reported -cne $runtimeIdentity) {
            throw 'UAT runtime identity does not match checkout runtime.'
        }
    }
    $requiredPackagePaths = @('ReadMe.bbcode', 'Changelog.bbcode', 'ReleaseReview.md')
    if (Test-Path -LiteralPath (Join-Path $addonRoot 'LICENSE') -PathType Leaf) {
        $requiredPackagePaths += 'LICENSE'
    }
    $paths = @($profile.ManifestFileName) + $runtimePaths + $requiredPackagePaths | Select-Object -Unique
    Assert-PackagePaths $paths
    Assert-EsouiRules | Out-Null
    $zipName = "$($profile.Name)-v$version.zip"
    $zipPath = Join-Path $currentReleaseRoot $zipName
    if (Test-Path -LiteralPath $zipPath) {
        throw "Frozen ZIP already exists: $zipPath"
    }
    if (Test-Path -LiteralPath $statePath) {
        throw "Freeze state already exists: $statePath"
    }
    $completed = if ($hotfix) {
        Complete-HotfixReleaseWaiver $review $version $reviewedCommit $profile
    }
    else {
        Complete-PackageReview $review $reviewedCommit
    }
    $reviewIsApproved = $completed -match '(?m)^Status: \[Approved for Release\]\s*$'
    $reviewHasCommit = $completed -match "(?m)^Release commit: $([regex]::Escape($reviewedCommit))\s*$"
    $reviewHasNoPendingItems = $completed -match '(?m)^- None\.\s*$'
    if (!$hotfix -and (-not $reviewIsApproved -or -not $reviewHasCommit -or -not $reviewHasNoPendingItems)) {
        throw 'Completed review failed final validation.'
    }
    $tempRoot = Join-Path ([IO.Path]::GetTempPath()) ("$Addon-freeze-" + [guid]::NewGuid().ToString('N'))
    $tempAddon = Join-Path $tempRoot $profile.Name
    $tempZip = Join-Path ([IO.Path]::GetTempPath()) ("$Addon-freeze-" + [guid]::NewGuid().ToString('N') + '.zip')
    $commitMade = $false
    $zipMoved = $false
    try {
        $null = New-Item -ItemType Directory -Path $tempAddon -Force
        foreach ($rel in $paths) {
            $dest = Join-Path $tempAddon $rel
            $null = New-Item -ItemType Directory -Path (Split-Path $dest -Parent) -Force
            if ($rel -eq 'ReleaseReview.md') {
                [IO.File]::WriteAllText($dest, $completed, [Text.UTF8Encoding]::new($false))
            }
            else {
                Copy-Item -LiteralPath (Join-Path $addonRoot $rel) -Destination $dest
            }
        }
        $records = @(foreach ($rel in $paths) {
                Get-Record (Join-Path $tempAddon $rel) $rel
            })
        Compress-Archive -Path $tempAddon -DestinationPath $tempZip -CompressionLevel Optimal
        Assert-ZipMatchesRecords $tempZip $records
        if ($hotfix) {
            Assert-HotfixReleaseWaiver $completed $version 'Publish' $profile
        }
        [IO.File]::WriteAllText($reviewPath, $completed, [Text.UTF8Encoding]::new($false))
        Invoke-Git @('add', '--', 'ReleaseReview.md') | Out-Null
        Invoke-Git @('commit', '-m', "Freeze release v$version", '--', 'ReleaseReview.md') | Out-Null
        $commitMade = $true
        $freezeCommit = Invoke-Git @('rev-parse', 'HEAD')
        $committed = Get-GitBytes @('show', "${freezeCommit}:ReleaseReview.md")
        $committedHash = [BitConverter]::ToString([Security.Cryptography.SHA256]::HashData($committed)).Replace('-', '')
        [IO.File]::WriteAllBytes((Join-Path $tempAddon 'ReleaseReview.md'), $committed)
        $records = @(foreach ($rel in $paths) {
                Get-Record (Join-Path $tempAddon $rel) $rel
            })
        $reviewRecord = @($records | Where-Object Path -EQ 'ReleaseReview.md')
        if ($reviewRecord.Count -ne 1 -or $reviewRecord[0].Hash -cne $committedHash) {
            throw 'Committed review hash does not equal its package record.'
        }
        Compress-Archive -Path $tempAddon -DestinationPath $tempZip -CompressionLevel Optimal -Force
        Assert-ZipMatchesRecords $tempZip $records
        $null = New-Item -ItemType Directory -Path $currentReleaseRoot -Force
        Move-Item -LiteralPath $tempZip -Destination $zipPath
        $zipMoved = $true
        $zipHash = (Get-FileHash $zipPath -Algorithm SHA256).Hash
        $state = [ordered]@{
            Schema          =2
            Addon           =$profile.Name
            Version         =$version
            ReleaseMode     =$(if ($hotfix) {
                    'Hotfix'
                }
                else {
                    'Review'
                })
            ReviewedCommit  =$reviewedCommit
            FreezeCommit    =$freezeCommit
            ArchiveName     =$zipName
            ArchiveSha256   =$zipHash
            RuntimeIdentity =$runtimeIdentity
            Records         =@($records | ForEach-Object {
                    @{
                        Path =$_.Path
                        Hash =$_.Hash
                    }
                })
        }
        $pending = "$statePath.tmp"
        $state | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $pending -Encoding utf8
        Move-Item -LiteralPath $pending -Destination $statePath
    }
    catch {
        if ($zipMoved -and (Test-Path -LiteralPath $zipPath)) {
            Remove-Item -LiteralPath $zipPath -Force
        }
        if (Test-Path -LiteralPath $statePath) {
            Remove-Item -LiteralPath $statePath -Force
        }
        if ($commitMade) {
            Invoke-Git @('reset', '--soft', 'HEAD~1') | Out-Null
            Invoke-Git @('reset', '--mixed', 'HEAD') | Out-Null
        }
        [IO.File]::WriteAllBytes($reviewPath, $original)
        throw
    }
    finally {
        if (Test-Path -LiteralPath $tempRoot) {
            Remove-Item -LiteralPath $tempRoot -Recurse -Force
        }
        if (Test-Path -LiteralPath $tempZip) {
            Remove-Item -LiteralPath $tempZip -Force
        }
    }
    Write-Output "Frozen release: $version"
    Write-Output "ZIP: $zipPath"
    Write-Output "ZIP SHA256: $zipHash"
    Write-Output "Freeze commit: $freezeCommit"
    Write-Output "After ESOUI accepts upload, place annotated tag v$version on freeze commit $freezeCommit."
    return
}
$state = Get-FreezeState
$version = [string]$state.Version
$tag = "v$version"
if ($Action -eq 'Discard') {
    if (-not[string]::IsNullOrWhiteSpace((Invoke-Git @('tag', '--list', $tag)))) {
        throw "Cannot discard frozen release after tag $tag exists."
    }
    if (-not[string]::IsNullOrWhiteSpace((Invoke-Git @('status', '--porcelain', '--untracked-files=all')))) {
        throw 'Discard requires a clean working tree.'
    }
    $bytes = Get-GitBytes @('show', "$($state.ReviewedCommit):ReleaseReview.md")
    [IO.File]::WriteAllBytes($reviewPath, $bytes)
    Invoke-Git @('add', '--', 'ReleaseReview.md') | Out-Null
    Invoke-Git @('commit', '-m', "Reopen release review v$version", '--', 'ReleaseReview.md') | Out-Null
    Remove-Item -LiteralPath (Join-Path $currentReleaseRoot $state.ArchiveName) -Force
    Remove-Item -LiteralPath $statePath -Force
    Write-Output "Removed frozen ZIP and freeze.json for $version; restored review from $($state.ReviewedCommit)."
    return
}
if (-not[string]::IsNullOrWhiteSpace((Invoke-Git @('status', '--porcelain', '--untracked-files=all')))) {
    throw 'Advance requires a clean working tree.'
}
$type = Invoke-Git @('cat-file', '-t', "refs/tags/$tag")
if ($type -cne 'tag') {
    throw "Advance requires annotated tag $tag."
}
$tagCommit = Invoke-Git @('rev-parse', "refs/tags/$tag^{commit}")
if ($tagCommit -cne [string]$state.FreezeCommit) {
    throw "Annotated tag $tag must point to freeze commit $($state.FreezeCommit)."
}
$manifestText = [regex]::Match($version, '^(\d+)\.(\d+)(?:\.(\d+))?$')
if (!$manifestText.Success) {
    throw "Invalid frozen version: $version"
}
$patchVersion = if ($manifestText.Groups[3].Success) {
    [int]$manifestText.Groups[3].Value
}
else {
    0
}
$next = '{0}.{1}.{2}' -f [int]$manifestText.Groups[1].Value, [int]$manifestText.Groups[2].Value, ($patchVersion + 1)
if ((Get-CheckoutVersion) -cne $version) {
    throw "Checkout version differs from frozen release $version."
}
Set-DevelopmentVersion $next
$sourceChange = Join-Path $sourceDocumentRoot 'Changelog.bbcode'
$bytes = [IO.File]::ReadAllBytes($sourceChange)
$bom = $bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191
$text = [Text.Encoding]::UTF8.GetString($bytes)
if ($text -notmatch '(?i)\[current version\]') {
    $eol = if ($text.Contains("`r`n")) {
        "`r`n"
    }
    elseif ($text.Contains("`r")) {
        "`r"
    }
    else {
        "`n"
    }
    $lines = [Collections.Generic.List[string]]::new()
    foreach ($line in ($text -split '\r\n|\n|\r')) {
        $lines.Add($line)
    }
    $title = -1
    for ($lineIndex = 0; $lineIndex -lt $lines.Count; $lineIndex++) {
        if ($lines[$lineIndex] -match '^\[SIZE="4"\]\[B\].* Changelog\[/B\]\[/SIZE\]$') {
            $title = $lineIndex
            break
        }
    }
    if ($title -lt 0) {
        throw 'Source Changelog does not contain expected title line.'
    }
    $at = $title + 1
    if ($at -lt $lines.Count -and $lines[$at] -eq '') {
        $at++
    }
    $block = [string[]]@('[SIZE="2"][B][current version][/B][/SIZE]', '', '[LIST]', '[/LIST]', '')
    $lines.InsertRange($at, $block)
    $text = $lines -join $eol
    if ($bom) {
        [IO.File]::WriteAllText($sourceChange, $text, [Text.UTF8Encoding]::new($true))
    }
    else {
        [IO.File]::WriteAllText($sourceChange, $text, [Text.UTF8Encoding]::new($false))
    }
}
$rootChange = Join-Path $addonRoot 'Changelog.bbcode'
Copy-Item -LiteralPath $sourceChange -Destination $rootChange -Force
$advancePaths = @(
    $profile.ManifestFileName,
    $profile.InitPath,
    'Project/Publishing/Source Documents/Changelog.bbcode',
    'Changelog.bbcode'
)
Invoke-Git (@('add', '--') + $advancePaths) | Out-Null
if ([string]::IsNullOrWhiteSpace((Invoke-Git @('diff', '--cached', '--name-only')))) {
    throw 'Advance did not change version or changelog files.'
}
Invoke-Git (@('commit', '-m', "Advance to $next", '--') + $advancePaths) | Out-Null
$zip = Join-Path $currentReleaseRoot $state.ArchiveName
if (Test-Path -LiteralPath $zip) {
    Remove-Item -LiteralPath $zip -Force
}
Remove-Item -LiteralPath $statePath -Force
Write-Output "Advanced checkout to $next."
Write-Output "Removed frozen ZIP: $zip"
Write-Output "Removed freeze state: $statePath"
