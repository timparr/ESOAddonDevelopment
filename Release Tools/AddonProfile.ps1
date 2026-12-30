function Get-AddonProfile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$Name,
        [string]$ProfileRoot
    )
    if ([string]::IsNullOrWhiteSpace($ProfileRoot)) {
        $ProfileRoot = Join-Path (Split-Path $PSScriptRoot -Parent) 'Release Profiles'
    }
    if (-not (Test-Path -LiteralPath $ProfileRoot -PathType Container)) {
        throw "Addon profile directory does not exist: $ProfileRoot"
    }
    $profileFiles = @(Get-ChildItem -LiteralPath $ProfileRoot -File -Filter '*.psd1' | Where-Object {
            [string]::Equals($_.BaseName, $Name, [System.StringComparison]::OrdinalIgnoreCase)
        })
    if ($profileFiles.Count -ne 1) {
        throw "Expected exactly one profile for addon '$Name' in '$ProfileRoot'; found $($profileFiles.Count)."
    }
    $profile = Import-PowerShellDataFile -LiteralPath $profileFiles[0].FullName
    if ($profile -isnot [hashtable]) {
        throw "Addon profile '$Name' must contain a hashtable."
    }
    $required = @(
        'SchemaVersion', 'Name', 'CheckoutPath', 'ManifestFileName', 'InitPath',
        'ManifestIdentity', 'RuntimeIdentity', 'DiagnosticsSavedVariable', 'MasAddonFolder',
        'ESOUI', 'OfflineTestEntryPoint', 'Capabilities', 'Unsupported'
    )
    foreach ($key in $required) {
        if (-not $profile.ContainsKey($key)) {
            throw "Addon profile '$Name' is missing required field '$key'."
        }
    }
    if ($profile.Count -ne $required.Count) {
        $unknown = @($profile.Keys | Where-Object {
                $_ -notin $required
            })
        throw "Addon profile '$Name' contains unsupported or ambiguous fields: $($unknown -join ', ')."
    }
    if ($profile.SchemaVersion -ne 2) {
        throw "Addon profile '$Name' has unsupported SchemaVersion '$($profile.SchemaVersion)'."
    }
    if ($profile.Name -cne $Name -or $profile.Name -notmatch '^[A-Za-z0-9_-]+$') {
        throw "Addon profile name '$($profile.Name)' does not exactly match requested name '$Name'."
    }
    if ($profile.CheckoutPath -isnot [string] -or
        [string]::IsNullOrWhiteSpace($profile.CheckoutPath) -or
        -not [System.IO.Path]::IsPathRooted($profile.CheckoutPath) -or
        $profile.CheckoutPath -match '[*?\[\]]' -or
        $profile.ManifestFileName -isnot [string] -or
        [string]::IsNullOrWhiteSpace($profile.ManifestFileName) -or
        $profile.MasAddonFolder -isnot [string] -or
        [string]::IsNullOrWhiteSpace($profile.MasAddonFolder)) {
        throw "Addon profile '$Name' has an empty, invalid, or non-absolute required path or manifest field."
    }
    if ([System.IO.Path]::IsPathRooted($profile.ManifestFileName) -or
        [System.IO.Path]::GetFileName($profile.ManifestFileName) -cne $profile.ManifestFileName -or
        $profile.ManifestFileName -notmatch '^[A-Za-z0-9_-]+\.txt$') {
        throw "Addon profile '$Name' has an invalid ManifestFileName."
    }
    if ($profile.MasAddonFolder -match '[*?\[\]]') {
        throw "Addon profile '$Name' contains wildcard characters in MasAddonFolder."
    }
    foreach ($groupName in @('ManifestIdentity', 'RuntimeIdentity', 'ESOUI', 'Capabilities', 'Unsupported')) {
        if ($profile[$groupName] -isnot [hashtable]) {
            throw "Addon profile '$Name' field '$groupName' must be a hashtable."
        }
    }
    $nestedRequired = @{
        ManifestIdentity = @('Title', 'SavedVariables')
        RuntimeIdentity  = @('Name', 'SettingsName')
        ESOUI            = @('Supported', 'AddonId')
        Capabilities     = @('PackageRelease', 'Publish')
        Unsupported      = @('PackageRelease', 'Publish', 'OfflineTestEntryPoint')
    }
    foreach ($groupName in $nestedRequired.Keys) {
        $group = $profile[$groupName]
        foreach ($key in $nestedRequired[$groupName]) {
            if (-not $group.ContainsKey($key)) {
                throw "Addon profile '$Name' is missing required field '$groupName.$key'."
            }
        }
        if ($group.Count -ne $nestedRequired[$groupName].Count) {
            $unknown = @($group.Keys | Where-Object {
                    $_ -notin $nestedRequired[$groupName]
                })
            throw "Addon profile '$Name' has unsupported or ambiguous fields in '$groupName': $($unknown -join ', ')."
        }
    }
    # An explicit $null SettingsName means that the addon keeps no settings, only diagnostics.
    $hasSettings = $null -ne $profile.RuntimeIdentity.SettingsName
    $identityFields = if ($hasSettings) { @('Name', 'SettingsName') } else { @('Name') }
    foreach ($field in $identityFields) {
        if ($profile.RuntimeIdentity[$field] -isnot [string] -or $profile.RuntimeIdentity[$field] -notmatch '^[A-Za-z0-9_-]+$') {
            throw "Addon profile '$Name' has invalid RuntimeIdentity.$field."
        }
    }
    if ($profile.Name -cne $profile.RuntimeIdentity.Name) {
        throw "Addon profile '$Name' must match RuntimeIdentity.Name."
    }
    if ($hasSettings -and $profile.RuntimeIdentity.SettingsName -cne $profile.ManifestIdentity.SavedVariables[0]) {
        throw "Addon profile '$Name' RuntimeIdentity.SettingsName must be the first ManifestIdentity.SavedVariables identifier."
    }
    if ($profile.ManifestIdentity.Title -isnot [string] -or
        [string]::IsNullOrWhiteSpace($profile.ManifestIdentity.Title) -or
        $profile.ManifestIdentity.Title -match '[\r\n]') {
        throw "Addon profile '$Name' has invalid ManifestIdentity.Title."
    }
    $savedVariables = $profile.ManifestIdentity.SavedVariables
    if ($savedVariables -isnot [array] -or $savedVariables.Count -lt 1 -or
        ($hasSettings -and $savedVariables.Count -lt 2) -or @($savedVariables | Where-Object {
                $_ -isnot [string] -or $_ -notmatch '^[A-Za-z0-9_-]+$'
            }).Count -gt 0) {
        throw "Addon profile '$Name' has invalid ManifestIdentity.SavedVariables."
    }
    $savedSet = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($savedVariable in $savedVariables) {
        if (-not $savedSet.Add($savedVariable)) {
            throw "Addon profile '$Name' contains duplicate SavedVariables identifiers."
        }
    }
    if (-not $hasSettings -and $savedVariables.Count -ne 1) {
        throw "Addon profile '$Name' without a SettingsName must list only its diagnostics table in ManifestIdentity.SavedVariables."
    }
    $diagnosticVariables = @($savedVariables | Select-Object -Skip ([int]$hasSettings))
    if ($profile.DiagnosticsSavedVariable -isnot [string] -or
        $profile.DiagnosticsSavedVariable -cnotin $diagnosticVariables) {
        throw (
            "Addon profile '$Name' must name a DiagnosticsSavedVariable listed in ManifestIdentity.SavedVariables, " +
            'after the settings table if the addon has one.'
        )
    }
    foreach ($field in @('PackageRelease', 'Publish')) {
        if ($profile.Capabilities[$field] -isnot [bool]) {
            throw "Addon profile '$Name' has invalid Capabilities.$field."
        }
    }
    $invalidSupportedTarget = $profile.ESOUI.Supported -and
        ($profile.ESOUI.AddonId -isnot [int] -or $profile.ESOUI.AddonId -lt 1)
    $invalidUnsupportedTarget = -not $profile.ESOUI.Supported -and
        $null -ne $profile.ESOUI.AddonId
    if ($profile.ESOUI.Supported -isnot [bool] -or
        $invalidSupportedTarget -or $invalidUnsupportedTarget) {
        throw "Addon profile '$Name' has invalid ESOUI publication target."
    }
    if ($profile.Capabilities.Publish -ne $profile.ESOUI.Supported) {
        throw "Addon profile '$Name' has conflicting publication capability fields."
    }
    foreach ($field in @('InitPath', 'OfflineTestEntryPoint')) {
        $value = $profile[$field]
        $missingRequiredPath = $field -eq 'InitPath' -and
            ($value -isnot [string] -or [string]::IsNullOrWhiteSpace($value))
        $invalidRelativePath = $null -ne $value -and
            ($value -isnot [string] -or
                [System.IO.Path]::IsPathRooted($value) -or
                $value -match '(^|[\\/])\.\.([\\/]|$)' -or
                $value -match '[*?\[\]]')
        if ($missingRequiredPath -or $invalidRelativePath) {
            throw "Addon profile '$Name' has an invalid relative $field."
        }
    }
    $profile.MasAddonFolder = $profile.MasAddonFolder.Replace('/', '\')
    if ([System.IO.Path]::IsPathRooted($profile.MasAddonFolder) -or $profile.MasAddonFolder -match '(^|\\)\.\.($|\\)') {
        throw "Addon profile '$Name' has an invalid MasAddonFolder."
    }
    foreach ($capability in @('PackageRelease', 'Publish')) {
        if (-not $profile.Capabilities[$capability] -and [string]::IsNullOrWhiteSpace($profile.Unsupported[$capability])) {
            throw "Addon profile '$Name' must explain unsupported $capability."
        }
    }
    if (($null -eq $profile.OfflineTestEntryPoint) -ne (-not [string]::IsNullOrWhiteSpace($profile.Unsupported.OfflineTestEntryPoint))) {
        throw "Addon profile '$Name' has conflicting offline test entry point metadata."
    }
    $profile.ProfilePath = $profileFiles[0].FullName
    $profile.CheckoutPath = [System.IO.Path]::GetFullPath($profile.CheckoutPath)
    return $profile
}
function Assert-AddonProfileCapability([hashtable]$AddonProfile, [ValidateSet('PackageRelease', 'Publish')][string]$Capability) {
    if ($null -eq $AddonProfile) {
        throw 'Addon profile is required.'
    }
    if (-not $AddonProfile.Capabilities[$Capability]) {
        throw "Addon '$($AddonProfile.Name)' cannot perform ${Capability}: $($AddonProfile.Unsupported[$Capability])."
    }
}
function Get-FileSha256([byte[]]$Bytes) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return [System.BitConverter]::ToString($sha.ComputeHash($Bytes)).Replace('-', '')
    }
    finally {
        $sha.Dispose()
    }
}
function Test-ManifestIgnoredLine([string]$Line) {
    return -not $Line -or $Line.StartsWith('#') -or $Line.StartsWith('--') -or $Line.StartsWith(';')
}
function Get-RuntimeIdentity([hashtable]$AddonProfile) {
    $root = $AddonProfile.CheckoutPath
    $manifestPath = Join-Path $root $AddonProfile.ManifestFileName
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "Manifest not found: $manifestPath"
    }
    $manifestText = [System.Text.Encoding]::GetEncoding(28591).GetString([System.IO.File]::ReadAllBytes($manifestPath))
    $rootPrefix = [System.IO.Path]::GetFullPath($root).TrimEnd('\') + '\'
    $paths = [System.Collections.Generic.List[string]]::new()
    $paths.Add($AddonProfile.ManifestFileName)
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $seen.Add([System.IO.Path]::GetFullPath($manifestPath)) | Out-Null
    foreach ($line in ($manifestText -split '\r?\n')) {
        $relative = $line.Trim().Replace('/', '\')
        if (Test-ManifestIgnoredLine $relative) {
            continue
        }
        if ([System.IO.Path]::IsPathRooted($relative)) {
            throw "Manifest entry must stay inside the add-on folder: $relative"
        }
        $full = [System.IO.Path]::GetFullPath((Join-Path $root $relative))
        if (-not $full.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Manifest entry must stay inside the add-on folder: $relative"
        }
        if (-not $seen.Add($full)) {
            throw "Duplicate manifest entry: $relative"
        }
        if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
            throw "Manifest-listed file does not exist: $relative"
        }
        $paths.Add($relative)
    }
    $initFullPath = [System.IO.Path]::GetFullPath((Join-Path $root $AddonProfile.InitPath))
    if (-not $seen.Contains($initFullPath)) {
        throw "Manifest must list $($AddonProfile.InitPath)."
    }
    $identityLines = foreach ($relative in $paths) {
        $file = if ($relative -eq $AddonProfile.ManifestFileName) {
            $manifestPath
        }
        else {
            Join-Path $root $relative
        }
        "$($relative.Replace('\', '/'))|$((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash)"
    }
    return Get-FileSha256 ([System.Text.Encoding]::UTF8.GetBytes((@($identityLines | Sort-Object -CaseSensitive) -join "`n")))
}
function Find-LuaTableEnd([string]$Text, [int]$OpeningBrace) {
    if ($OpeningBrace -lt 0 -or $OpeningBrace -ge $Text.Length -or $Text[$OpeningBrace] -ne '{') {
        return -1
    }
    $depth = 0
    $quote = [char]0
    $escaped = $false
    $lineComment = $false
    for ($index = $OpeningBrace; $index -lt $Text.Length; $index++) {
        $character = $Text[$index]
        if ($lineComment) {
            if ($character -eq "`n") {
                $lineComment = $false
            }
            continue
        }
        if ($quote -ne [char]0) {
            if ($escaped) {
                $escaped = $false
            }
            elseif ($character -eq '\') {
                $escaped = $true
            }
            elseif ($character -eq $quote) {
                $quote = [char]0
            }
            continue
        }
        if ($character -eq '-' -and $index + 1 -lt $Text.Length -and $Text[$index + 1] -eq '-') {
            $lineComment = $true
            $index++
            continue
        }
        if ($character -eq '"' -or $character -eq "'") {
            $quote = $character
        }
        elseif ($character -eq '{') {
            $depth++
        }
        elseif ($character -eq '}') {
            $depth--
            if ($depth -eq 0) {
                return $index
            }
        }
    }
    return -1
}
function Get-ReleaseSuiteResult {
    # Reads the release-test result line from an ESO SavedVariables file. The file is external
    # input, so data problems return a failed result with a reason instead of throwing.
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][ValidateNotNull()][hashtable]$AddonProfile,
        [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$SavedVariablesPath,
        [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$ExpectedVersion
    )
    $variable = $AddonProfile.DiagnosticsSavedVariable
    $result = [ordered]@{
        Addon              = $AddonProfile.Name
        SavedVariablesPath = $SavedVariablesPath
        Variable           = $variable
        Passed             = $false
        Reason             = $null
        Line               = $null
        Timestamp          = $null
        Version            = $null
        RuntimeApiVersion  = $null
        PassedCount        = $null
        Total              = $null
    }
    function Fail([string]$Reason) {
        $result.Reason = $Reason
        return [pscustomobject]$result
    }
    if (-not (Test-Path -LiteralPath $SavedVariablesPath -PathType Leaf)) {
        return Fail "SavedVariables file not found. Reload or log out after the Release Test Suite run so ESO writes it."
    }
    $content = [System.IO.File]::ReadAllText($SavedVariablesPath)
    $blocks = [regex]::Matches($content, "(?ms)^$([regex]::Escape($variable))[ \t]*=(?<body>.*?)(?=^[A-Za-z_][A-Za-z0-9_]*[ \t]*=|\z)")
    if ($blocks.Count -ne 1) {
        return Fail "Expected exactly one top-level '$variable' table; found $($blocks.Count)."
    }
    $diagnostics = $blocks[0].Groups['body'].Value
    $suites = [regex]::Matches($diagnostics, '(?m)^[ \t]*\["releaseSuite"\]\s*=\s*\{')
    if ($suites.Count -eq 0) {
        return Fail "releaseSuite is missing from '$variable'; run the Release Test Suite in this installation, then reload or log out."
    }
    if ($suites.Count -ne 1) {
        return Fail "Expected exactly one releaseSuite table in '$variable'; found $($suites.Count)."
    }
    $openingBrace = $suites[0].Index + $suites[0].Length - 1
    $closingBrace = Find-LuaTableEnd $diagnostics $openingBrace
    if ($closingBrace -lt 0) {
        return Fail "releaseSuite table is malformed or incomplete."
    }
    $suite = $diagnostics.Substring($openingBrace + 1, $closingBrace - $openingBrace - 1)
    $apiVersions = [regex]::Matches($suite, '\["testReportsApiVersion"\]\s*=\s*(?<value>[^,\r\n}]+)')
    if ($apiVersions.Count -gt 1) {
        return Fail "Expected at most one releaseSuite.testReportsApiVersion value; found $($apiVersions.Count)."
    }
    if ($apiVersions.Count -eq 1) {
        $apiVersionText = $apiVersions[0].Groups['value'].Value.Trim()
        $apiVersion = [int]0
        if ($apiVersionText -notmatch '^\d+$' -or
            -not [int]::TryParse($apiVersionText, [ref]$apiVersion) -or $apiVersion -lt 1) {
            return Fail "releaseSuite.testReportsApiVersion is malformed: '$apiVersionText'."
        }
        $result.RuntimeApiVersion = $apiVersion
    }
    $reports = [regex]::Matches($suite, '\["testReports"\]\s*=\s*"(?<line>(?:[^"\\\r\n]|\\.)*)"')
    if ($reports.Count -ne 1) {
        if ($suite -match '\["testReports"\]') {
            return Fail "releaseSuite.testReports is not a single text value."
        }
        return Fail "releaseSuite.testReports is missing; run the Release Test Suite in this installation."
    }
    $line = [regex]::Replace($reports[0].Groups['line'].Value, '\\(.)', '$1')
    $result.Line = $line
    $match = [regex]::Match($line, '^(?<timestamp>\d+) \| (?<version>[^|]+?) \| (?<state>.+)$')
    if (-not $match.Success -or $match.Groups['version'].Value -cne $match.Groups['version'].Value.Trim()) {
        return Fail "releaseSuite.testReports is malformed: '$line'."
    }
    $timestamp = [long]0
    if (-not [long]::TryParse($match.Groups['timestamp'].Value, [ref]$timestamp)) {
        return Fail "releaseSuite.testReports has an out-of-range timestamp: '$line'."
    }
    $result.Timestamp = $timestamp
    $result.Version = $match.Groups['version'].Value
    $reviewIds = [regex]::Matches($suite, '\["testReportsReviewId"\]\s*=\s*(?<value>[^,\r\n}]+)')
    if ($reviewIds.Count -gt 1) {
        return Fail "Expected at most one releaseSuite.testReportsReviewId value; found $($reviewIds.Count)."
    }
    $reviewId = $null
    if ($reviewIds.Count -eq 1) {
        $reviewIdText = $reviewIds[0].Groups['value'].Value.Trim()
        $reviewIdMatch = [regex]::Match($reviewIdText, '^"(?<value>(?:[^"\\]|\\.)*)"$')
        if (-not $reviewIdMatch.Success -or $reviewIdMatch.Groups['value'].Value.Length -eq 0) {
            return Fail "releaseSuite.testReportsReviewId is malformed: '$reviewIdText'."
        }
        $reviewId = $reviewIdMatch.Groups['value'].Value
    }
    $explicitComplete = $match.Groups['state'].Value -match ' \| COMPLETE$'
    if ($explicitComplete -and $null -eq $reviewId) {
        return Fail "releaseSuite.testReportsReviewId is required for an explicit COMPLETE report."
    }
    $counts = [regex]::Match($match.Groups['state'].Value, '^(?<passed>\d+)/(?<total>\d+) tests passed(?: \| COMPLETE)?$')
    if (-not $counts.Success) {
        return Fail "The release suite did not complete: '$($match.Groups['state'].Value)'."
    }
    $passedCount, $total = [int]0, [int]0
    if (-not [int]::TryParse($counts.Groups['passed'].Value, [ref]$passedCount) -or
        -not [int]::TryParse($counts.Groups['total'].Value, [ref]$total)) {
        return Fail "releaseSuite.testReports has invalid counts: '$line'."
    }
    $result.PassedCount = $passedCount
    $result.Total = $total
    if ($result.Total -lt 1 -or $result.PassedCount -gt $result.Total) {
        return Fail "releaseSuite.testReports has invalid counts: '$line'."
    }
    if ($result.Version -cne $ExpectedVersion) {
        return Fail "Result version '$($result.Version)' does not match the candidate version '$ExpectedVersion'."
    }
    if ($result.PassedCount -ne $result.Total) {
        return Fail "$($result.PassedCount)/$($result.Total) tests passed; every test must pass."
    }
    $result.Passed = $true
    return [pscustomobject]$result
}
