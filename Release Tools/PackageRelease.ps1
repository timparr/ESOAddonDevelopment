[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$Addon,
    [string]$ProfileRoot,
    [ValidateSet("Stage", "Finalize", "Cancel", "Backup", "RuntimeIdentity")]
    [string]$Action = "Stage"
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot 'ReleaseWaiver.ps1')
$profile = Get-AddonProfile -Name $Addon -ProfileRoot $ProfileRoot
Assert-AddonProfileCapability $profile 'PackageRelease'
Assert-AddonProfileCapability $profile 'DevReleaseSplit'
$masRoot = [System.IO.Path]::GetFullPath((Split-Path $PSScriptRoot -Parent))
$addonRoot = $profile.DevCheckoutPath
if (-not (Test-Path -LiteralPath $addonRoot -PathType Container) -or
    (Split-Path $addonRoot -Leaf) -cne $profile.Installation.DevName) {
    throw "Profile DEV checkout does not exist with the configured installation name: $addonRoot"
}
$candidateRoot = Join-Path (Split-Path $addonRoot -Parent) $profile.Installation.ReleaseName
$manifestPath = Join-Path $addonRoot $profile.ManifestFileName
$masAddonRoot = Join-Path $masRoot $profile.MasAddonFolder
$publishRoot = Join-Path $masAddonRoot 'Publish'
$stateDirectory = Join-Path $publishRoot '.release-test'
$statePath = Join-Path $stateDirectory 'state.json'
$currentReleaseRoot = Join-Path $publishRoot 'Current release'
$reviewPath = Join-Path $currentReleaseRoot 'ReleaseReview.md'
$readmePath = Join-Path $currentReleaseRoot 'ReadMe.bbcode'
$changelogPath = Join-Path $currentReleaseRoot 'Changelog.bbcode'
$sourceDocumentPaths = @(
    'Project\Publishing\Source Documents\ReadMe-Header.bbcode'
    'Project\Publishing\Source Documents\ReadMe-Body.bbcode'
    'Project\Publishing\Source Documents\Changelog.bbcode'
)
$finalReleaseDocuments = [ordered]@{
    "ReadMe.bbcode" = $readmePath
    "Changelog.bbcode" = $changelogPath
}

function Backup-SavedVariables {
    $liveRoot = Split-Path (Split-Path $addonRoot -Parent) -Parent
    $savedVariablesDirectory = Join-Path $liveRoot "SavedVariables"
    $installationNames = @((Split-Path $candidateRoot -Leaf), (Split-Path $addonRoot -Leaf))
    $sourceFiles = @(foreach ($name in $installationNames) {
        $path = Join-Path $savedVariablesDirectory "$name.lua"
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            Get-Item -LiteralPath $path
        }
    })
    if ($sourceFiles.Count -eq 0) {
        Write-Warning "No ESO saved variables files found for '$($installationNames -join "', '")' in '$savedVariablesDirectory'; no backup was created. Confirm the active profile before gameplay testing."
        return
    }

    $backupDirectory = Join-Path $masAddonRoot "Saved Variable Backups"
    $null = New-Item -ItemType Directory -Path $backupDirectory -Force
    $timestamp = [datetime]::UtcNow.ToString("yyyyMMdd-HHmmssfff'Z'")
    foreach ($sourceFile in $sourceFiles) {
        $backupBaseName = if ($sourceFile.BaseName -eq $profile.Installation.DevName) {
            $profile.Installation.DevName
        } else {
            $profile.Installation.ReleaseName + '_RELEASE'
        }
        $backupPath = Join-Path $backupDirectory "$backupBaseName-$timestamp.lua"
        $suffix = 1
        while (Test-Path -LiteralPath $backupPath) {
            $backupPath = Join-Path $backupDirectory "$backupBaseName-$timestamp-$suffix.lua"
            $suffix++
        }
        Copy-Item -LiteralPath $sourceFile.FullName -Destination $backupPath
        $sourceHash = (Get-FileHash -LiteralPath $sourceFile.FullName -Algorithm SHA256).Hash
        $backupHash = (Get-FileHash -LiteralPath $backupPath -Algorithm SHA256).Hash
        if ($sourceHash -ne $backupHash) {
            throw "SavedVariables backup verification failed: '$backupPath'. Do not begin gameplay testing."
        }
        Write-Output "SavedVariables source: $($sourceFile.FullName)"
        Write-Output "SavedVariables backup: $backupPath"
        Write-Output "SavedVariables backup SHA256: $backupHash"
    }
    Write-Output "Backup is the last-on-disk snapshot, not necessarily ESO's current in-memory settings. Exit ESO before restoring it."
}

function Assert-NoLinks([string]$Path) {
    $items = @((Get-Item -LiteralPath $Path -Force)) + @(Get-ChildItem -LiteralPath $Path -Force -Recurse)
    foreach ($item in $items) {
        # OneDrive placeholders are reparse points too, but do not redirect paths.
        if ($item.LinkType -in @("Junction", "SymbolicLink")) {
            throw "Release paths must not contain junctions or symbolic links: $($item.FullName)"
        }
    }
}

function Get-FileRecord([string]$Path, [string]$RelativePath) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Required release file is missing: $Path"
    }
    [pscustomobject]@{
        Path = $RelativePath
        Hash = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    }
}

function Get-AddOnVersion([string]$Version) {
    if ($Version -notmatch '^(\d+)\.(\d+)(?:\.(\d+))?$') {
        throw "Expected major.minor.patch version (legacy major.minor is accepted as patch zero)."
    }
    $major = [long]$Matches[1]
    $minor = [long]$Matches[2]
    $patch = [long]$Matches[3]
    if ($major -gt 214748 -or $minor -gt 99 -or $patch -gt 99) {
        throw "AddOnVersion encoding requires minor/patch components from 0 to 99 and a positive 32-bit integer result."
    }
    $integerVersion = $major * 10000 + $minor * 100 + $patch
    if ($integerVersion -lt 1 -or $integerVersion -gt [int]::MaxValue) {
        throw "AddOnVersion encoding requires a positive 32-bit integer result."
    }
    return [int]$integerVersion
}

function Set-DevelopmentVersion([string]$Version) {
    $integerVersion = Get-AddOnVersion $Version
    $initPath = Join-Path $addonRoot $profile.InitPath
    $manifest = Get-Content -LiteralPath $manifestPath -Raw
    $init = Get-Content -LiteralPath $initPath -Raw
    $manifestBytes = [System.IO.File]::ReadAllBytes($manifestPath)
    $initBytes = [System.IO.File]::ReadAllBytes($initPath)
    if ([regex]::Matches($manifest, '(?m)^## Version: [^\r\n]*').Count -ne 1 -or
        [regex]::Matches($manifest, '(?m)^## AddOnVersion: [^\r\n]*').Count -ne 1 -or
        [regex]::Matches($init, '(?m)^    Version = .+,\r?$').Count -ne 1) {
        throw "Cannot update development version: expected one manifest Version, AddOnVersion, and runtime version."
    }
    $updatedManifest = [regex]::Replace($manifest, '(?m)^## Version: [^\r\n]*', "## Version: $Version")
    $updatedManifest = [regex]::Replace($updatedManifest, '(?m)^## AddOnVersion: [^\r\n]*', "## AddOnVersion: $integerVersion")
    try {
        $utf8WithoutBom = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText($manifestPath, $updatedManifest, $utf8WithoutBom)
        [System.IO.File]::WriteAllText(
            $initPath, ([regex]::Replace($init, '(?m)^    Version = [^\r\n]*', "    Version = `"$Version`",")),
            $utf8WithoutBom
        )
    } catch {
        [System.IO.File]::WriteAllBytes($manifestPath, $manifestBytes)
        [System.IO.File]::WriteAllBytes($initPath, $initBytes)
        throw
    }
    Write-Output "Development version is now $Version"
}

function Get-CandidateRecords {
    Assert-NoLinks $candidateRoot
    $prefix = $candidateRoot + [System.IO.Path]::DirectorySeparatorChar
    foreach ($file in Get-ChildItem -LiteralPath $candidateRoot -File -Recurse -Force | Sort-Object FullName) {
        Get-FileRecord $file.FullName $file.FullName.Substring($prefix.Length)
    }
}

function Get-DevelopmentRuntimeIdentity {
    $manifestLines = @(Get-Content -LiteralPath $manifestPath)
    $rootPrefix = $addonRoot + [System.IO.Path]::DirectorySeparatorChar
    $runtimeFiles = [System.Collections.Generic.List[string]]::new()
    $seenPaths = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($line in $manifestLines) {
        $relativePath = $line.Trim().Replace('/', '\')
        if (-not $relativePath -or $relativePath.StartsWith("#") -or $relativePath.StartsWith("--")) {
            continue
        }
        $path = [System.IO.Path]::GetFullPath((Join-Path $addonRoot $relativePath))
        if ([System.IO.Path]::IsPathRooted($relativePath) -or
            -not $path.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Manifest entry must stay inside the add-on folder: $relativePath"
        }
        if (-not $seenPaths.Add($relativePath)) {
            throw "Duplicate manifest entry: $relativePath"
        }
        $runtimeFiles.Add($relativePath)
    }
    if (-not $seenPaths.Contains($profile.InitPath)) {
        throw "The development manifest must include $($profile.InitPath)."
    }
    $records = @(foreach ($relativePath in $runtimeFiles) {
        Get-FileRecord (Join-Path $addonRoot $relativePath) $relativePath
    })
    return Get-HotfixRuntimeIdentity $records @($runtimeFiles) $profile
}

function Set-ReviewPendingItemsComplete([string]$Content) {
    $lines = @($Content -split "\r?\n")
    $sectionStart = [Array]::IndexOf($lines, "### Pending items")
    if ($sectionStart -lt 0) {
        throw "Release review Pending items section was not found."
    }
    $sectionEnd = $lines.Count
    for ($index = $sectionStart + 1; $index -lt $lines.Count; $index++) {
        if ($lines[$index] -match '^### ') {
            $sectionEnd = $index
            break
        }
    }
    $updated = [System.Collections.Generic.List[string]]::new()
    for ($index = 0; $index -le $sectionStart; $index++) { $updated.Add($lines[$index]) }
    $updated.Add("")
    $updated.Add("- None.")
    for ($index = $sectionEnd; $index -lt $lines.Count; $index++) { $updated.Add($lines[$index]) }
    return ($updated -join "`r`n")
}

function Set-ReviewSummaryPackageComplete([string]$Content) {
    $lines = [System.Collections.Generic.List[string]]::new()
    foreach ($line in ($Content -split "\r?\n")) { $lines.Add($line) }
    $sectionStart = $lines.IndexOf("### Summary")
    if ($sectionStart -lt 0) {
        throw "Release review Summary section was not found."
    }
    $sectionEnd = $lines.Count
    for ($index = $sectionStart + 1; $index -lt $lines.Count; $index++) {
        if ($lines[$index] -match '^### ') {
            $sectionEnd = $index
            break
        }
    }
    $updated = $false
    for ($index = $sectionStart + 1; $index -lt $sectionEnd; $index++) {
        $updatedLine = [regex]::Replace(
            $lines[$index],
            '(?i)final package verification is pending',
            'final package verification passed'
        )
        if ($updatedLine -ne $lines[$index]) {
            $lines[$index] = $updatedLine
            $updated = $true
        }
    }
    if (-not $updated) {
        $summaryLine = $sectionEnd - 1
        while ($summaryLine -gt $sectionStart -and [string]::IsNullOrWhiteSpace($lines[$summaryLine])) {
            $summaryLine--
        }
        if ($summaryLine -eq $sectionStart) {
            throw "Release review Summary section is empty."
        }
        if ($lines[$summaryLine] -notmatch '(?i)final package verification passed') {
            $lines[$summaryLine] += " Final package verification passed."
        }
    }
    return ($lines -join "`r`n")
}

function Complete-PackageReview([string]$Content, [string]$Version) {
    $packageChecks = @(
        @{
            Marker = "Confirm the intended top-level add-on folder(s)"
            Result = "PASS: Finalize verified $($profile.Installation.ReleaseName)-v$Version.zip against the frozen candidate; the final package hash is provided with the approval request."
        }
        @{
            Marker = "Exclude executables unless a documented ESOUI exception permits them"
            Result = "PASS: The final ZIP contains only the frozen runtime files and approved release documents; excluded files are absent."
        }
        @{
            Marker = "Required upload files are the ReadMe, Changelog, and ZIP file"
            Result = "PASS: The final ZIP contains the approved combined ReadMe, Changelog, and review; all entries were byte-verified and the retained ZIP hash matches."
        }
    )
    $lines = $Content -split "\r?\n"
    $inChecks = $false
    $matched = @{}
    for ($index = 0; $index -lt $lines.Count; $index++) {
        if ($lines[$index] -eq "### Checks performed and results") {
            $inChecks = $true
            continue
        }
        if ($lines[$index] -match '^### ') {
            $inChecks = $false
            continue
        }
        if (-not $inChecks -or $lines[$index] -notmatch '^\| .+ \|$' -or
            $lines[$index] -match '^\|[-| ]+\|$') {
            continue
        }
        $cells = @($lines[$index].Trim('|').Split('|') | ForEach-Object { $_.Trim() })
        if ($cells.Count -ne 3) {
            throw "Unexpected release review check row: $($lines[$index])"
        }
        foreach ($packageCheck in $packageChecks) {
            if ($cells[0].Contains($packageCheck.Marker)) {
                if ($matched.ContainsKey($packageCheck.Marker) -or
                    $cells[2] -notmatch '^(PENDING(?:\s|:|$)|ACCEPTED F-\d+: .*\S)') {
                    throw "Expected one pending or author-accepted package check for '$($packageCheck.Marker)'."
                }
                $matched[$packageCheck.Marker] = $true
                if ($cells[2] -match '^PENDING(?:\s|:|$)') {
                    $cells[2] = $packageCheck.Result
                } else {
                    $cells[2] += " Final package bytes verified against the frozen candidate."
                }
                $lines[$index] = "| $($cells[0]) | $($cells[1]) | $($cells[2]) |"
            }
        }
    }
    if ($matched.Count -ne $packageChecks.Count) {
        throw "Release review does not contain all expected pending package checks."
    }
    $completed = $lines -join "`r`n"
    $completed = [regex]::Replace(
        $completed,
        '(?m)^Status: \[Not Approved\]\s*$',
        "Status: [Approved for Release]"
    )
    if ($completed -eq $Content) {
        throw "Release review package checks could not be completed."
    }
    $completed = Set-ReviewPendingItemsComplete $completed
    return Set-ReviewSummaryPackageComplete $completed
}

function Assert-ZipMatchesRecords([string]$ArchivePath, [object[]]$PackageRecords) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $expectedEntries = @{}
    foreach ($record in $PackageRecords) {
        $entryName = "$($profile.Installation.ReleaseName)/$($record.Path.Replace('\', '/'))"
        if ($expectedEntries.ContainsKey($entryName)) {
            throw "Duplicate package file path: $entryName"
        }
        $expectedEntries[$entryName] = $record.Hash
    }
    $archive = [System.IO.Compression.ZipFile]::OpenRead($ArchivePath)
    try {
        foreach ($entry in $archive.Entries) {
            if (-not $expectedEntries.ContainsKey($entry.FullName)) {
                throw "Unexpected or duplicate ZIP entry: $($entry.FullName)"
            }
            $stream = $entry.Open()
            $sha = [System.Security.Cryptography.SHA256]::Create()
            try {
                $hash = [System.BitConverter]::ToString($sha.ComputeHash($stream)).Replace("-", "")
            } finally {
                $sha.Dispose()
                $stream.Dispose()
            }
            if ($hash -ne $expectedEntries[$entry.FullName]) {
                throw "ZIP file differs from the verified package: $($entry.FullName)"
            }
            $expectedEntries.Remove($entry.FullName)
        }
        if ($expectedEntries.Count -gt 0) {
            throw "ZIP is missing finalized release files."
        }
    } finally {
        $archive.Dispose()
    }
}

function Read-TestState {
    if (-not (Test-Path -LiteralPath $statePath -PathType Leaf)) {
        throw "No staged release test exists. Run -Action Stage first."
    }
    $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
    if ($state.Schema -ne 1 -or $state.SourceRoot -ne $addonRoot -or $state.CandidateRoot -ne $candidateRoot) {
        throw "Release-test state does not belong to this checkout."
    }
    if ($Action -eq "Finalize" -and $state.Completed) {
        throw "This release test is already finalized. Cancel to remove the installed release before staging another."
    }
    if ($Action -eq "Finalize" -and -not (Test-Path -LiteralPath $candidateRoot -PathType Container)) {
        throw "The staged candidate is missing. Restore it before finalizing or cancelling."
    }
    if (Test-Path -LiteralPath $candidateRoot) {
        Assert-NoLinks $candidateRoot
    }
    return $state
}

function Assert-ReleaseReview(
    [string]$Content,
    [string]$Version,
    [string]$CandidateHash,
    [bool]$RequireCandidateHash,
    [bool]$AllowPendingPackageChecks = $false
) {
    $requiredStatus = if (-not $RequireCandidateHash) {
        "Approved to Test"
    } elseif ($AllowPendingPackageChecks) {
        "Not Approved"
    } else {
        "Approved for Release"
    }
    if ($Content -notmatch "(?m)^Status: \[$([regex]::Escape($requiredStatus))\]\s*$") {
        throw "Release review Status must be [$requiredStatus] for this release action."
    }
    foreach ($field in @("Reviewer", "Add-on", "Reviewed source")) {
        $fieldMatch = [regex]::Match($Content, "(?m)^$([regex]::Escape($field)): (.+?)\s*$")
        if (-not $fieldMatch.Success -or $fieldMatch.Groups[1].Value -match '^(<|TODO|TBD)') {
            throw "Release review must identify '$field'."
        }
    }
    $reviewedAtMatch = [regex]::Match($Content, '(?m)^Reviewed \(UTC\): (\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z)\s*$')
    $reviewedAt = [datetime]::MinValue
    if (-not $reviewedAtMatch.Success -or -not [datetime]::TryParseExact(
        $reviewedAtMatch.Groups[1].Value, "yyyy-MM-dd'T'HH:mm:ss'Z'",
        [System.Globalization.CultureInfo]::InvariantCulture,
        [System.Globalization.DateTimeStyles]::AssumeUniversal, [ref]$reviewedAt
    )) {
        throw "Release review must contain a valid 'Reviewed (UTC): YYYY-MM-DDTHH:mm:ssZ'."
    }
    if ($Content -notmatch "(?m)^Release version: $([regex]::Escape($Version))\s*$") {
        throw "Release review must identify the agreed version ($Version)."
    }
    if ($RequireCandidateHash -and $Content -notmatch "(?m)^Candidate SHA256: $([regex]::Escape($CandidateHash))\s*$") {
        throw "Release review must identify the frozen candidate with 'Candidate SHA256: $CandidateHash'."
    }
    if (-not $RequireCandidateHash -and $Content -notmatch '(?m)^Candidate SHA256: <filled after staging>\s*$') {
        throw "Release review must contain the Candidate SHA256 placeholder before staging."
    }
    $reviewStatusMatch = [regex]::Match(
        $Content, '(?m)^Review status: (COMPLETE - no findings|COMPLETE - findings present)\s*$'
    )
    if (-not $reviewStatusMatch.Success) {
        throw "Release review must be complete with no unresolved findings before this release action."
    }
    $modeMatch = [regex]::Match($Content, '(?m)^Review mode: (DELTA|FULL)\s*$')
    if (-not $modeMatch.Success) {
        throw "Release review must specify Review mode as DELTA or FULL."
    }
    $baselineMatch = [regex]::Match($Content, '(?m)^Baseline review: ([^\r\n]+)')
    $baseline = if ($baselineMatch.Success) { $baselineMatch.Groups[1].Value.Trim() } else { "" }
    if (-not $baseline -or $baseline -match '^(<|TODO|TBD)' -or
        ($modeMatch.Groups[1].Value -eq "DELTA" -and $baseline -match '^NONE\b')) {
        throw "Release review must identify its approved Baseline review (or NONE for FULL)."
    }
    foreach ($section in @(
        "Review scope", "Checks performed and results", "Test results", "Summary",
        "Findings", "Documentation review", "Version recommendation", "Changes reviewed"
    )) {
        if ($Content -notmatch "(?m)^#{1,3} $([regex]::Escape($section))\s*$") {
            throw "Release review is incomplete: $section"
        }
    }
    if ($Content -match '(?m)^- \[ \] ') {
        throw "Release review contains unchecked requirements or unresolved/failed checks."
    }
    $syntheticRate = [regex]::Match($Content, '(?m)^- (\d+)/(\d+) synthetic tests passed(?:\s+.*)?$')
    if (-not $syntheticRate.Success -or
        [decimal]$syntheticRate.Groups[1].Value -gt [decimal]$syntheticRate.Groups[2].Value) {
        throw "Release review must record the synthetic unit-test pass/fail rate."
    }
    if ($Content -notmatch '(?m)^- DEV UAT: PASS; runtime identity: [A-Fa-f0-9]{64}; .+\S\s*$') {
        throw "Release review must record passing DEV UAT, its runtime identity, and actual observations before staging."
    }
    if ($RequireCandidateHash -and
        $Content -notmatch '(?m)^- Release candidate verification: PASS; .+\S\s*$') {
        throw "Release review must record actual release-candidate verification before finalization."
    }
    $userTestRate = [regex]::Match($Content, '(?m)^- (\d+)/(\d+) user driven unit tests passed\s*$')
    $hasUserTestRate = $userTestRate.Success
    if ($hasUserTestRate -and
        ([decimal]$userTestRate.Groups[2].Value -lt 1 -or
         [decimal]$userTestRate.Groups[1].Value -gt [decimal]$userTestRate.Groups[2].Value)) {
        throw "Release review must record a valid user-driven unit-test pass/fail rate."
    }
    if ($hasUserTestRate -and
        [decimal]$userTestRate.Groups[1].Value -ne [decimal]$userTestRate.Groups[2].Value) {
        throw "All DEV user-driven unit tests must pass before staging and finalization."
    }
    if (-not $hasUserTestRate) {
        if ($RequireCandidateHash) {
            throw "Release review must record DEV user-driven unit-test pass/fail rates before finalization."
        }
        throw "Release review must record DEV user-driven unit-test results before staging."
    }
    $summaryMatch = [regex]::Match($Content, '(?ms)^### Summary\s*\r?\n(?<body>.*?)(?=^### |\z)')
    $findingsMatch = [regex]::Match($Content, '(?ms)^### Findings\s*\r?\n(?<body>.*?)(?=^### |\z)')
    $changesMatch = [regex]::Match($Content, '(?ms)^### Changes reviewed\s*\r?\n(?<body>.*?)(?=^### |\z)')
    $versionMatch = [regex]::Match($Content, '(?ms)^### Version recommendation\s*\r?\n(?<body>.*?)(?=^### |\z)')
    $incompleteSections = [System.Collections.Generic.List[string]]::new()
    if (-not $summaryMatch.Success -or
        [string]::IsNullOrWhiteSpace($summaryMatch.Groups["body"].Value.Trim()) -or
        $summaryMatch.Groups["body"].Value -match '<Summary of the report\.>') {
        $incompleteSections.Add("Summary")
    }
    $findingLines = @($findingsMatch.Groups["body"].Value -split '\r?\n' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    $noFindings = $findingLines.Count -eq 1 -and
        $findingLines[0] -eq "- No findings identified in the assessed scope."
    $acceptedFindings = @{}
    $findingIds = @{}
    $resolvedFindings = $findingLines.Count -gt 0
    foreach ($line in $findingLines) {
        $resolved = [regex]::Match($line, '^- \*\*(F-\d+) — RESOLVED\.')
        if ($resolved.Success) {
            if ($findingIds.ContainsKey($resolved.Groups[1].Value)) { $resolvedFindings = $false }
            $findingIds[$resolved.Groups[1].Value] = $true
            continue
        }
        $accepted = [regex]::Match($line,
            "^- \*\*(F-\d+) — ACCEPTED BY AUTHOR\.\*\* @Tim-P accepted for $([regex]::Escape($Version)) \[(review|synthetic-tests \d+/\d+|user-tests \d+/\d+)\]: .*\S")
        if (-not $accepted.Success -or $findingIds.ContainsKey($accepted.Groups[1].Value)) {
            $resolvedFindings = $false
            continue
        }
        $findingIds[$accepted.Groups[1].Value] = $true
        $acceptedFindings[$accepted.Groups[1].Value] = @{
            Scope = $accepted.Groups[2].Value
            Referenced = $false
        }
    }
    $validFindings = if ($reviewStatusMatch.Groups[1].Value -eq "COMPLETE - no findings") {
        $noFindings
    } else {
        $resolvedFindings
    }
    if (-not $findingsMatch.Success -or -not $validFindings) {
        $incompleteSections.Add("Findings")
    }
    if (-not $changesMatch.Success -or $changesMatch.Groups["body"].Value -match 'List the examined') {
        $incompleteSections.Add("Changes reviewed")
    }
    if (-not $versionMatch.Success -or
        [string]::IsNullOrWhiteSpace($versionMatch.Groups["body"].Value.Trim()) -or
        $versionMatch.Groups["body"].Value -match '<Recommend the next') {
        $incompleteSections.Add("Version recommendation")
    }
    if ($incompleteSections.Count) {
        throw "Release review must complete these sections: $($incompleteSections -join ', ')."
    }
    $acceptResult = {
        param([string]$Result)
        $match = [regex]::Match($Result, '^ACCEPTED (F-\d+): .*\S')
        if (-not $match.Success -or -not $acceptedFindings.ContainsKey($match.Groups[1].Value)) {
            return $false
        }
        $acceptedFindings[$match.Groups[1].Value].Referenced = $true
        return $true
    }
    $checkSection = [regex]::Match($Content, '(?ms)^### Checks performed and results\s*\r?\n(?<body>.*?)(?=^### |\z)')
    $checkRows = @($checkSection.Groups["body"].Value -split '\r?\n' | Where-Object { $_ -match '^\| .+ \|$' -and $_ -notmatch '^\|[-| ]+\|$' })
    $pendingCheckLabels = [System.Collections.Generic.List[string]]::new()
    foreach ($row in $checkRows | Select-Object -Skip 1) {
        $cells = @($row.Trim('|').Split('|') | ForEach-Object { $_.Trim() })
        $prefilledResult = $cells.Count -eq 3 -and
            $cells[2] -in @("Certified by @Tim-P", "See documentation review")
        if ($cells.Count -ne 3 -or $cells[1] -notin @("Yes", "No") -or
            (-not $prefilledResult -and
             $cells[2] -notmatch '^(PASS|FAIL|PENDING|UNRESOLVED|N/A)(?:\s|:|$)' -and
             -not (& $acceptResult $cells[2]))) {
            throw "Release review has an incomplete row in Checks performed and results: $row"
        }
        if ($cells[2] -match '^(FAIL|UNRESOLVED)(?:\s|:|$)') {
            throw "Release review contains an unresolved/failed check: $row"
        }
        if ($cells[2] -match '^PENDING(?:\s|:|$)') {
            $pendingCheckLabels.Add($cells[0])
        }
        if ($RequireCandidateHash -and -not $AllowPendingPackageChecks -and
            $cells[2] -match '^PENDING(?:\s|:|$)') {
            throw "Release review still contains a pending check before finalization: $row"
        }
    }
    $pendingSection = [regex]::Match($Content, '(?ms)^### Pending items\s*\r?\n(?<body>.*?)(?=^### |\z)')
    if (-not $pendingSection.Success) {
        throw "Release review must contain the Pending items section."
    }
    $pendingItems = @($pendingSection.Groups["body"].Value -split '\r?\n' |
        Where-Object { $_ -match '^- ' -and $_ -notmatch '^- <' -and $_ -notmatch '^- None\.$' })
    if ($RequireCandidateHash -and -not $AllowPendingPackageChecks -and $pendingItems.Count -gt 0) {
        throw "Release review still has Pending items before finalization."
    }
    if ($AllowPendingPackageChecks) {
        $packageChecks = @(
            @{ Check = "Confirm the intended top-level add-on folder(s)"; Item = "runtime files and archive contents" }
            @{ Check = "Exclude executables unless a documented ESOUI exception permits them"; Item = "(exclusions)" }
            @{ Check = "Required upload files are the ReadMe, Changelog, and ZIP file"; Item = "(required upload files)" }
        )
        if ($pendingItems.Count -ne $pendingCheckLabels.Count -or
            @($pendingItems | Where-Object { $_ -notmatch '^- Package and installation \(' }).Count -gt 0) {
            throw "Only the three package-verification checks may remain pending before finalization."
        }
        $matchedPending = 0
        foreach ($packageCheck in $packageChecks) {
            $rows = @($checkRows | Select-Object -Skip 1 | Where-Object { $_.Contains($packageCheck.Check) })
            if ($rows.Count -ne 1) {
                throw "Only the three package-verification checks may remain pending before finalization."
            }
            $cells = @($rows[0].Trim('|').Split('|') | ForEach-Object { $_.Trim() })
            $itemCount = @($pendingItems | Where-Object { $_.Contains($packageCheck.Item) }).Count
            if ($cells[2] -match '^PENDING(?:\s|:|$)') {
                $matchedPending++
                if ($itemCount -ne 1) {
                    throw "Pending items must identify each package-verification check exactly once."
                }
            } elseif ($cells[2] -notmatch '^ACCEPTED F-\d+: .*\S' -or $itemCount -ne 0) {
                throw "Only the three package-verification checks may remain pending before finalization."
            }
        }
        if ($matchedPending -ne $pendingCheckLabels.Count) {
            throw "Only the three package-verification checks may remain pending before finalization."
        }
    }
    $documentationSection = [regex]::Match($Content, '(?ms)^### Documentation review\s*\r?\n(?<body>.*?)(?=^### |\z)')
    $documentationRows = @($documentationSection.Groups["body"].Value -split '\r?\n' |
        Where-Object { $_ -match '^\| .+ \|$' -and $_ -notmatch '^\|[-| ]+\|$' })
    foreach ($row in $documentationRows | Select-Object -Skip 1) {
        $cells = @($row.Trim('|').Split('|') | ForEach-Object { $_.Trim() })
        if ($cells.Count -ne 3 -or
            ($cells[2] -notmatch '^PASS(?:\s|:|$)' -and -not (& $acceptResult $cells[2]))) {
            throw "Release review has an incomplete row in Documentation review: $row"
        }
    }
    foreach ($id in $acceptedFindings.Keys) {
        if (-not $acceptedFindings[$id].Referenced) {
            throw "Release review must complete these sections: Findings (accepted finding $id is not referenced)."
        }
    }
    $acceptedScopes = @($acceptedFindings.Values | Where-Object { $_.Referenced } | ForEach-Object { $_.Scope })
    if ($syntheticRate.Groups[1].Value -ne $syntheticRate.Groups[2].Value -and
        $acceptedScopes -notcontains "synthetic-tests $($syntheticRate.Groups[1].Value)/$($syntheticRate.Groups[2].Value)") {
        throw "Release review records failing synthetic tests without author acceptance."
    }
    if ($hasUserTestRate -and $userTestRate.Groups[1].Value -ne $userTestRate.Groups[2].Value -and
        $acceptedScopes -notcontains "user-tests $($userTestRate.Groups[1].Value)/$($userTestRate.Groups[2].Value)") {
        throw "Release review records failing user-driven unit tests without author acceptance."
    }
}

function Remove-Candidate {
    # Retain ownership state until removal succeeds, allowing recovery after a failure.
    if (Test-Path -LiteralPath $candidateRoot) {
        Assert-NoLinks $candidateRoot
        Remove-Item -LiteralPath $candidateRoot -Recurse -Force
    }
    Remove-Item -LiteralPath $statePath
    Write-Output "Script-owned release installation removed. Development was left unchanged."
}

if ($Action -eq "RuntimeIdentity") {
    Write-Output "DEV UAT runtime identity: $(Get-DevelopmentRuntimeIdentity)"
    return
}
if ($Action -eq "Backup") {
    Backup-SavedVariables
    return
}
if ($Action -in @("Stage", "Cancel")) {
    Write-Warning "ESO may remain open. Do not reload the UI or change characters while installed files are being changed."
}
if ($Action -eq "Cancel") {
    $null = Read-TestState
    Remove-Candidate
    return
}

if ($Action -eq "Stage") {
    if (Test-Path -LiteralPath $statePath) {
        throw "A release installation is already managed by this script. Cancel to remove it before staging another."
    }
    if (Test-Path -LiteralPath $candidateRoot) {
        throw "Refusing to overwrite an existing installation: $candidateRoot"
    }
} else {
    $state = Read-TestState
}

if ($Action -eq "Stage") {
$sourceManifestPath = $manifestPath
if (-not (Test-Path -LiteralPath $sourceManifestPath -PathType Leaf)) {
    throw "Development manifest not found: $sourceManifestPath"
}
$manifestLines = @(Get-Content -LiteralPath $sourceManifestPath)
$manifestBytes = [System.IO.File]::ReadAllBytes($sourceManifestPath)
$byteEncoding = [System.Text.Encoding]::GetEncoding(28591)
$manifestContent = $byteEncoding.GetString($manifestBytes)
foreach ($declaration in @(
    @{ Name = "Title"; Expected = "(?m)^## Title: $([regex]::Escape($profile.ManifestIdentity.DevTitle))(?: - [^\r\n]+)?(?=\r?$)" }
    @{ Name = "SavedVariables"; Expected = "(?m)^## SavedVariables: $([regex]::Escape((@($profile.ManifestIdentity.DevSavedVariables) + @($profile.ManifestIdentity.ExtraSavedVariables)) -join ' '))(?=\r?$)" }
)) {
    if ([regex]::Matches($manifestContent, "(?m)^##[ `t]*$($declaration.Name)[ `t]*:").Count -ne 1 -or
        [regex]::Matches($manifestContent, $declaration.Expected).Count -ne 1) {
        throw "Expected exactly one DEV manifest $($declaration.Name) declaration with the expected identity."
    }
}
$versionLines = @($manifestLines | Where-Object { $_ -match '^##\s*Version:\s*(.+?)\s*$' })
if ($versionLines.Count -ne 1) {
    throw "The manifest must define exactly one ## Version."
}
$version = [regex]::Match($versionLines[0], '^##\s*Version:\s*(.+?)\s*$').Groups[1].Value
if ($version -notmatch '^[A-Za-z0-9._-]+$') {
    throw "Invalid package version: $version"
}
if ($version -notmatch '^(\d+)\.(\d+)(?:\.(\d+))?$') {
    throw "Expected major.minor.patch version (legacy major.minor is accepted as patch zero)."
}
$nextPatchVersion = "{0}.{1}.{2}" -f [int]$Matches[1], [int]$Matches[2], (1 + [int]$Matches[3])
$integerVersion = Get-AddOnVersion $version
$null = Get-AddOnVersion $nextPatchVersion
$integerVersionLines = @($manifestLines | Where-Object { $_ -match '^##\s*AddOnVersion:' })
if ($integerVersionLines.Count -ne 1 -or
    $integerVersionLines[0] -notmatch "^## AddOnVersion: $integerVersion\s*$") {
    throw "The manifest must define exactly one ## AddOnVersion: $integerVersion matching Version $version."
}

$manifestFiles = [System.Collections.Generic.List[string]]::new()
$seenPaths = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$rootPrefix = $addonRoot + [System.IO.Path]::DirectorySeparatorChar
foreach ($line in $manifestLines) {
    $relativePath = $line.Trim().Replace('/', '\')
    if (-not $relativePath -or $relativePath.StartsWith("#") -or $relativePath.StartsWith("--")) {
        continue
    }
    $sourcePath = [System.IO.Path]::GetFullPath((Join-Path $addonRoot $relativePath))
    if ([System.IO.Path]::IsPathRooted($relativePath) -or -not $sourcePath.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Manifest entry must stay inside the add-on folder: $relativePath"
    }
    if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
        throw "Manifest-listed file does not exist: $relativePath"
    }
    if (-not $seenPaths.Add($sourcePath)) {
        throw "Duplicate manifest entry: $relativePath"
    }
    $manifestFiles.Add($relativePath)
}
if (-not $manifestFiles.Contains($profile.LoadCheckPath) -or -not $manifestFiles.Contains($profile.InitPath) -or
    $manifestFiles.IndexOf($profile.LoadCheckPath) -ge $manifestFiles.IndexOf($profile.InitPath)) {
    throw "The development manifest must include $($profile.LoadCheckPath) before $($profile.InitPath)."
}
$runtimeFiles = @($manifestFiles)
$sourceInitBytes = [System.IO.File]::ReadAllBytes((Join-Path $addonRoot $profile.InitPath))
$sourceInitContent = $byteEncoding.GetString($sourceInitBytes)
if ([regex]::Matches($sourceInitContent, '(?m)^[ \t]*Version[ \t]*=').Count -ne 1 -or
    [regex]::Matches($sourceInitContent, "(?m)^    Version = `"$([regex]::Escape($version))`",(?=\r?$)").Count -ne 1) {
    throw "Runtime version must match the manifest version $version."
}
$releaseInitBytes = Convert-InstallationInit $sourceInitBytes "DEV" $profile
$titlePattern = '(?m)^(## Title: )' + [regex]::Escape($profile.ManifestIdentity.DevTitle) + '(?= - |[\r\n]|$)'
$titleEvaluator = [System.Text.RegularExpressions.MatchEvaluator]{ param($match) $match.Groups[1].Value + $profile.ManifestIdentity.ReleaseTitle }
$releaseManifestContent = [regex]::Replace($manifestContent, $titlePattern, $titleEvaluator)
$savedVariablesPattern = '(?m)^(## SavedVariables: )' + [regex]::Escape($profile.ManifestIdentity.DevSavedVariables) + '(?= |[\r\n]|$)'
$savedVariablesEvaluator = [System.Text.RegularExpressions.MatchEvaluator]{ param($match) $match.Groups[1].Value + $profile.ManifestIdentity.ReleaseSavedVariables }
$releaseManifestContent = [regex]::Replace($releaseManifestContent, $savedVariablesPattern, $savedVariablesEvaluator)
foreach ($relativePath in $sourceDocumentPaths) {
    $documentPath = Join-Path $addonRoot $relativePath
    if (-not (Test-Path -LiteralPath $documentPath -PathType Leaf) -or
        (Get-Item -LiteralPath $documentPath).Length -eq 0) {
        throw "Prepare nonempty release source files before staging: $relativePath"
    }
    if ([string]::IsNullOrWhiteSpace([System.IO.File]::ReadAllText($documentPath))) {
        throw "Prepare nonempty release source files before staging: $relativePath"
    }
}
foreach ($requiredReleaseFile in @($readmePath, $changelogPath, $reviewPath)) {
    if (-not (Test-Path -LiteralPath $requiredReleaseFile -PathType Leaf) -or
        [string]::IsNullOrWhiteSpace([System.IO.File]::ReadAllText($requiredReleaseFile))) {
        throw "Prepare the current release report, combined readme, and changelog before staging: $requiredReleaseFile"
    }
}
$initialReviewContent = [System.IO.File]::ReadAllText($reviewPath)
$releaseMode = if (Test-HotfixReleaseWaiver $initialReviewContent) { "Hotfix" } else { "Review" }
if ($releaseMode -eq "Hotfix") {
    Assert-HotfixReleaseWaiver $initialReviewContent $version "" "Stage" $profile
} else {
    Assert-ReleaseReview $initialReviewContent $version "" $false
}
$sourceEntries = @(
    @{ IdentityPath = "DEV\$($profile.ManifestFileName)"; Path = $sourceManifestPath }
    @{ IdentityPath = 'MAS\Processes\Release.md'; Path = Join-Path $masRoot 'Processes\Release.md' }
    @{ IdentityPath = 'MAS\Processes\Templates\ReleaseReview.md'; Path = Join-Path $masRoot 'Processes\Templates\ReleaseReview.md' }
    @{ IdentityPath = 'MAS\Release Tools\PackageRelease.ps1'; Path = Join-Path $PSScriptRoot 'PackageRelease.ps1' }
    @{ IdentityPath = 'MAS\Release Tools\ReleaseWaiver.ps1'; Path = Join-Path $PSScriptRoot 'ReleaseWaiver.ps1' }
    @{ IdentityPath = 'MAS\Release Tools\AddonProfile.ps1'; Path = Join-Path $PSScriptRoot 'AddonProfile.ps1' }
    @{ IdentityPath = 'MAS\Release Tools\Publish-ESOUI.ps1'; Path = Join-Path $PSScriptRoot 'Publish-ESOUI.ps1' }
    @{ IdentityPath = 'CONFIG\AddonProfile.psd1'; Path = $profile.ProfilePath }
    @{ IdentityPath = 'MAS\Processes\Templates\HotfixReleaseWaiver.md'; Path = Join-Path $masRoot 'Processes\Templates\HotfixReleaseWaiver.md' }
) + @($sourceDocumentPaths | ForEach-Object {
    @{ IdentityPath = "DEV\$_"; Path = Join-Path $addonRoot $_ }
}) + @($manifestFiles | ForEach-Object {
    @{ IdentityPath = $_; Path = Join-Path $addonRoot $_ }
})
$sourceRecords = @(foreach ($entry in $sourceEntries) {
    Get-FileRecord $entry.Path $entry.IdentityPath
})
if ($releaseMode -eq "Hotfix") {
    Assert-HotfixRuntimeIdentity $initialReviewContent $sourceRecords $runtimeFiles $profile
} else {
    $reportedDevUatIdentity = [regex]::Match(
        $initialReviewContent, '(?m)^- DEV UAT: PASS; runtime identity: ([A-Fa-f0-9]{64});'
    ).Groups[1].Value.ToUpperInvariant()
    $currentDevRuntimeIdentity = Get-HotfixRuntimeIdentity $sourceRecords $runtimeFiles $profile
    if ($reportedDevUatIdentity -ne $currentDevRuntimeIdentity) {
        throw "DEV UAT runtime identity does not match the source being staged."
    }
}

    Backup-SavedVariables
    $null = New-Item -ItemType Directory -Path $stateDirectory -Force
    $null = New-Item -ItemType Directory -Path $candidateRoot
    try {
        [System.IO.File]::WriteAllBytes(
            (Join-Path $candidateRoot ($profile.Installation.ReleaseName + '.txt')),
            $byteEncoding.GetBytes($releaseManifestContent)
        )
        foreach ($relativePath in $runtimeFiles) {
            $destination = Join-Path $candidateRoot $relativePath
            $null = New-Item -ItemType Directory -Path (Split-Path $destination -Parent) -Force
            Copy-Item -LiteralPath (Join-Path $addonRoot $relativePath) -Destination $destination
        }
        [System.IO.File]::WriteAllBytes((Join-Path $candidateRoot $profile.InitPath), $releaseInitBytes)
        $candidateManifest = $byteEncoding.GetString([System.IO.File]::ReadAllBytes((Join-Path $candidateRoot ($profile.Installation.ReleaseName + '.txt'))))
        $expectedTitle = '(?m)^## Title: ' + [regex]::Escape($profile.ManifestIdentity.ReleaseTitle) + '(?: - [^\r\n]+)?\r?$'
        $expectedSavedVariables = '(?m)^## SavedVariables: ' + [regex]::Escape($profile.ManifestIdentity.ReleaseSavedVariables)
        if ($profile.ManifestIdentity.ExtraSavedVariables.Count -gt 0) {
            $expectedSavedVariables += ' ' + (($profile.ManifestIdentity.ExtraSavedVariables | ForEach-Object { [regex]::Escape($_) }) -join ' ')
        }
        $expectedSavedVariables += '\r?$'
        if ($candidateManifest -notmatch $expectedTitle -or $candidateManifest -notmatch $expectedSavedVariables) {
            throw "Candidate manifest identity does not agree with the release runtime."
        }
        $null = Convert-InstallationInit ([System.IO.File]::ReadAllBytes((Join-Path $candidateRoot $profile.InitPath))) "Release" $profile
        Copy-Item -LiteralPath $readmePath -Destination (Join-Path $candidateRoot "ReadMe.bbcode")
        $candidateRecords = @(Get-CandidateRecords)
        if ($releaseMode -eq "Hotfix") {
            Assert-HotfixRuntimeIdentity $initialReviewContent $candidateRecords $runtimeFiles $profile `
                ([System.IO.File]::ReadAllBytes((Join-Path $candidateRoot $profile.InitPath)))
        }
        $candidateIdentity = (@($candidateRecords | ForEach-Object { "$($_.Path)|$($_.Hash)" } | Sort-Object) -join "`n")
        $identitySha = [System.Security.Cryptography.SHA256]::Create()
        try {
            $candidateHash = [System.BitConverter]::ToString(
                $identitySha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($candidateIdentity))
            ).Replace("-", "")
        } finally {
            $identitySha.Dispose()
        }
        $reviewContent = $initialReviewContent
        if ($reviewContent -notmatch '(?m)^Candidate SHA256: <filled after staging>\s*$') {
            throw "Release review template must contain the Candidate SHA256 placeholder."
        }
        $reviewContent = [regex]::Replace($reviewContent, '(?m)^Release version: <agreed major\.minor\.patch version>\s*$', "Release version: $version")
        $reviewContent = [regex]::Replace($reviewContent, '(?m)^Candidate SHA256: <filled after staging>\s*$', "Candidate SHA256: $candidateHash")
        [System.IO.File]::WriteAllText($reviewPath, $reviewContent, [System.Text.UTF8Encoding]::new($false))
        $state = [ordered]@{
            Schema = 1
            Completed = $false
            SourceRoot = $addonRoot
            CandidateRoot = $candidateRoot
            Version = $version
            ReleaseMode = $releaseMode
            RuntimeFiles = $runtimeFiles
            StagedAt = [datetime]::UtcNow.ToString("o")
            Sources = $sourceRecords
            Candidate = $candidateRecords
        }
        $state | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $statePath -Encoding UTF8
        Set-DevelopmentVersion $nextPatchVersion
    } catch {
        # Do not leave an unrecorded candidate after failed staging.
        Remove-Item -LiteralPath $candidateRoot -Recurse -Force
        if (Test-Path -LiteralPath $statePath) { Remove-Item -LiteralPath $statePath }
        [System.IO.File]::WriteAllText($reviewPath, $initialReviewContent, [System.Text.UTF8Encoding]::new($false))
        throw
    }
    Write-Output "Staged release $version at $candidateRoot"
    Write-Output "Staging finished. Only runtime files and the prepared combined ReadMe.bbcode were copied into the test installation."
    if ($releaseMode -eq "Hotfix") {
        Write-Output "DEV UAT was accepted before staging under the explicit hotfix waiver. Verify the staged candidate identity; reloading the release installation is not required."
    } else {
        Write-Output "Select only $($profile.Installation.ReleaseName) in your release-test add-on profile, then reload the UI. Verify Installation=$($profile.Installation.ReleaseName), runtime version=$version, AddOnVersion=$integerVersion, and no enabled DEV copy."
        Write-Output "The staged runtime matches the DEV-tested runtime identity. Verify release identity and load, then run only checks that depend on the release installation or SavedVariables; do not repeat Debug Key autotests or manual transfers."
    }
    Write-Output "Installations use separate settings globals. Any automatic backup is only the last-on-disk snapshot."
    if ($releaseMode -eq "Hotfix") {
        Write-Output "Hotfix waiver accepted. Full standards review is explicitly skipped; focused tests, DEV UAT evidence, and all package integrity checks remain required."
    }
    if ($releaseMode -eq "Hotfix") {
        Write-Output "DEV UAT evidence is recorded. After verifying the candidate, run Finalize to verify the waiver, documents, and package."
    } else {
        Write-Output "After release-candidate verification, update the Current release documents and report. Finalize copies the approved documents and report into the test installation and packages its files."
    }
    Write-Output "To remove this installation, run -Action Cancel without reloading during removal; then select DEV only and reload."
    return
}

$version = $state.Version
$sha = [System.Security.Cryptography.SHA256]::Create()
try {
    $candidateIdentity = (@($state.Candidate | ForEach-Object { "$($_.Path)|$($_.Hash)" } | Sort-Object) -join "`n")
    $candidateHash = [System.BitConverter]::ToString(
        $sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($candidateIdentity))
    ).Replace("-", "")
} finally {
    $sha.Dispose()
}
$expectedCandidate = @($state.Candidate | ForEach-Object { "$($_.Path)|$($_.Hash)" } | Sort-Object)
$actualCandidate = @(Get-CandidateRecords | ForEach-Object { "$($_.Path)|$($_.Hash)" } | Sort-Object)
if (@(Compare-Object $expectedCandidate $actualCandidate).Count -gt 0) {
    throw "Release candidate files changed since staging. Cancel and stage a fresh candidate for testing."
}
if (-not (Test-Path -LiteralPath $reviewPath -PathType Leaf)) {
    throw "Prepare the current release report or authorized hotfix waiver before finalizing."
}
$reviewContent = [System.IO.File]::ReadAllText($reviewPath)
$releaseMode = if ($state.PSObject.Properties["ReleaseMode"] -and $state.ReleaseMode -eq "Hotfix") {
    "Hotfix"
} else {
    "Review"
}
if ($releaseMode -eq "Hotfix") {
    Assert-HotfixReleaseWaiver $reviewContent $version $candidateHash "Finalize" $profile
    Assert-HotfixRuntimeIdentity $reviewContent @($state.Sources) @($state.RuntimeFiles) $profile
    Assert-HotfixRuntimeIdentity $reviewContent @($state.Candidate) @($state.RuntimeFiles) $profile `
        ([System.IO.File]::ReadAllBytes((Join-Path $candidateRoot $profile.InitPath)))
} else {
    Assert-ReleaseReview $reviewContent $version $candidateHash $true $true
    $reportedDevUatIdentity = [regex]::Match(
        $reviewContent, '(?m)^- DEV UAT: PASS; runtime identity: ([A-Fa-f0-9]{64});'
    ).Groups[1].Value.ToUpperInvariant()
    $sourceDevUatIdentity = Get-HotfixRuntimeIdentity @($state.Sources) @($state.RuntimeFiles) $profile
    $candidateDevUatIdentity = Get-HotfixRuntimeIdentity @($state.Candidate) @($state.RuntimeFiles) $profile `
        ([System.IO.File]::ReadAllBytes((Join-Path $candidateRoot $profile.InitPath)))
    if ($reportedDevUatIdentity -ne $sourceDevUatIdentity -or
        $reportedDevUatIdentity -ne $candidateDevUatIdentity) {
        throw "DEV UAT runtime identity does not match the frozen release candidate."
    }
}

$archiveName = "$($profile.Installation.ReleaseName)-v$version.zip"
$archivePath = Join-Path $currentReleaseRoot $archiveName
if (Test-Path -LiteralPath $archivePath) {
    throw "Package already exists: $archivePath. Preserve it and prepare a clean Current release folder before another release."
}
$archiveDirectory = Join-Path $publishRoot "Archive"
$retainedArchive = Join-Path $archiveDirectory $archiveName
if (Test-Path -LiteralPath $retainedArchive) {
    throw "Archived release already exists: $retainedArchive. Do not overwrite a prior release."
}
$packagingRoot = Join-Path ([System.IO.Path]::GetTempPath()) ($Addon + "-package-" + [guid]::NewGuid().ToString("N"))
$preliminaryArchive = Join-Path ([System.IO.Path]::GetTempPath()) ($Addon + "-preliminary-" + [guid]::NewGuid().ToString("N") + ".zip")
$temporaryArchive = Join-Path ([System.IO.Path]::GetTempPath()) ($Addon + "-" + [guid]::NewGuid().ToString("N") + ".zip")
$candidateReadmePath = Join-Path $candidateRoot "ReadMe.bbcode"
$originalReview = [System.IO.File]::ReadAllBytes($reviewPath)
$originalCandidateDocuments = @{}
foreach ($relativePath in @("ReadMe.bbcode", "Changelog.bbcode", "ReleaseReview.md")) {
    $candidateDocumentPath = Join-Path $candidateRoot $relativePath
    $originalCandidateDocuments[$relativePath] = if (Test-Path -LiteralPath $candidateDocumentPath -PathType Leaf) {
        [System.IO.File]::ReadAllBytes($candidateDocumentPath)
    } else {
        $null
    }
}
$candidateDocumentsApplied = $false
$reviewUpdated = $false
$archiveCreated = $false
$retainedArchiveCreated = $false
$packageVerified = $false
try {
    $null = New-Item -ItemType Directory -Path $packagingRoot
    $packagingAddon = Join-Path $packagingRoot $profile.Installation.ReleaseName
    Copy-Item -LiteralPath $candidateRoot -Destination $packagingAddon -Recurse
    foreach ($relativePath in $finalReleaseDocuments.Keys) {
        $source = $finalReleaseDocuments[$relativePath]
        if (-not (Test-Path -LiteralPath $source -PathType Leaf) -or
            [string]::IsNullOrWhiteSpace([System.IO.File]::ReadAllText($source))) {
            throw "Prepare nonempty final release documentation before finalization: $source"
        }
        Copy-Item -LiteralPath $source -Destination (Join-Path $packagingAddon $relativePath) -Force
    }
    [System.IO.File]::WriteAllText(
        (Join-Path $packagingAddon "ReleaseReview.md"), $reviewContent, [System.Text.UTF8Encoding]::new($false)
    )
    $preliminaryRecords = @(Get-ChildItem -LiteralPath $packagingAddon -File -Recurse -Force | ForEach-Object {
        Get-FileRecord $_.FullName $_.FullName.Substring($packagingAddon.Length + 1)
    })
    Compress-Archive -LiteralPath $packagingAddon -DestinationPath $preliminaryArchive -CompressionLevel Optimal
    Assert-ZipMatchesRecords $preliminaryArchive $preliminaryRecords

    if ($releaseMode -eq "Hotfix") {
        $finalReviewContent = Complete-HotfixReleaseWaiver $reviewContent $version $candidateHash $profile
        Assert-HotfixReleaseWaiver $finalReviewContent $version $candidateHash "Publish" $profile
    } else {
        $finalReviewContent = Complete-PackageReview $reviewContent $version
        Assert-ReleaseReview $finalReviewContent $version $candidateHash $true
    }
    [System.IO.File]::WriteAllText(
        (Join-Path $packagingAddon "ReleaseReview.md"), $finalReviewContent, [System.Text.UTF8Encoding]::new($false)
    )
    $packageRecords = @(Get-ChildItem -LiteralPath $packagingAddon -File -Recurse -Force | ForEach-Object {
        Get-FileRecord $_.FullName $_.FullName.Substring($packagingAddon.Length + 1)
    })
    Compress-Archive -LiteralPath $packagingAddon -DestinationPath $temporaryArchive -CompressionLevel Optimal
    Assert-ZipMatchesRecords $temporaryArchive $packageRecords

    $candidateDocumentsApplied = $true
    foreach ($relativePath in $finalReleaseDocuments.Keys) {
        Copy-Item -LiteralPath $finalReleaseDocuments[$relativePath] `
            -Destination (Join-Path $candidateRoot $relativePath) -Force
    }
    [System.IO.File]::WriteAllText(
        (Join-Path $candidateRoot "ReleaseReview.md"), $finalReviewContent, [System.Text.UTF8Encoding]::new($false)
    )
    $candidateFinalRecords = @(Get-CandidateRecords)
    $expectedFinalRecords = @($packageRecords | ForEach-Object { "$($_.Path)|$($_.Hash)" } | Sort-Object)
    $actualFinalRecords = @($candidateFinalRecords | ForEach-Object { "$($_.Path)|$($_.Hash)" } | Sort-Object)
    if (@(Compare-Object $expectedFinalRecords $actualFinalRecords).Count -gt 0) {
        throw "Finalized test-installation files differ from the verified package."
    }
    $reviewUpdated = $true
    [System.IO.File]::WriteAllText($reviewPath, $finalReviewContent, [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $temporaryArchive -Destination $archivePath
    $archiveCreated = $true
    $archiveHash = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash
    $null = New-Item -ItemType Directory -Path $archiveDirectory -Force
    $retainedStream = [System.IO.File]::Open($retainedArchive, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write)
    $retainedArchiveCreated = $true
    try {
        $sourceStream = [System.IO.File]::OpenRead($archivePath)
        try {
            $sourceStream.CopyTo($retainedStream)
        } finally {
            $sourceStream.Dispose()
        }
    } finally {
        $retainedStream.Dispose()
    }
    if ((Get-FileHash -LiteralPath $retainedArchive -Algorithm SHA256).Hash -ne $archiveHash) {
        throw "The retained ZIP copy does not match the finalized package."
    }
    $packageVerified = $true
} catch {
    if (-not $packageVerified) {
        if ($candidateDocumentsApplied) {
            foreach ($relativePath in $originalCandidateDocuments.Keys) {
                $candidateDocumentPath = Join-Path $candidateRoot $relativePath
                $originalContent = $originalCandidateDocuments[$relativePath]
                if ($null -eq $originalContent) {
                    if (Test-Path -LiteralPath $candidateDocumentPath) {
                        Remove-Item -LiteralPath $candidateDocumentPath
                    }
                } else {
                    [System.IO.File]::WriteAllBytes($candidateDocumentPath, $originalContent)
                }
            }
        }
        if ($reviewUpdated) {
            [System.IO.File]::WriteAllBytes($reviewPath, $originalReview)
        }
        if ($retainedArchiveCreated -and (Test-Path -LiteralPath $retainedArchive)) {
            Remove-Item -LiteralPath $retainedArchive
        }
        if ($archiveCreated -and (Test-Path -LiteralPath $archivePath)) {
            Remove-Item -LiteralPath $archivePath
        }
    }
    throw
} finally {
    if (Test-Path -LiteralPath $preliminaryArchive) {
        Remove-Item -LiteralPath $preliminaryArchive
    }
    if (Test-Path -LiteralPath $temporaryArchive) {
        Remove-Item -LiteralPath $temporaryArchive
    }
    if (Test-Path -LiteralPath $packagingRoot) {
        Remove-Item -LiteralPath $packagingRoot -Recurse -Force
    }
}
Write-Output "Created verified release package: $archivePath"
Write-Output "Archive SHA256: $archiveHash"
Write-Output "Candidate file-set SHA256: $candidateHash"
try {
    $state.Completed = $true
    $state | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $statePath -Encoding UTF8
} catch {
    throw "Package verified at '$archivePath' (archive SHA256: $archiveHash), but completion-state recording failed: $($_.Exception.Message) Do not overwrite or re-finalize the package; repair the managed completion state before further release actions."
}
Write-Output "Release installation retained for gameplay. Use your add-on profiles to select release OR development."
Write-Output "Retained release ZIP: $retainedArchive"
Write-Output "Prepared upload handoff folder: $currentReleaseRoot"
if ($releaseMode -eq "Hotfix") {
    Write-Output "Hotfix waiver: full standards review skipped; package checks passed."
} else {
    Write-Output "Final review: Approved for Release; package checks passed."
}
Start-Process explorer.exe -ArgumentList ('"' + $currentReleaseRoot + '"')
