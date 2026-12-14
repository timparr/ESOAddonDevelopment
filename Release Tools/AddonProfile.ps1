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
    $profileFiles = @(Get-ChildItem -LiteralPath $ProfileRoot -File -Filter '*.psd1' |
        Where-Object { [string]::Equals($_.BaseName, $Name, [System.StringComparison]::OrdinalIgnoreCase) })
    if ($profileFiles.Count -ne 1) {
        throw "Expected exactly one profile for addon '$Name' in '$ProfileRoot'; found $($profileFiles.Count)."
    }
    $profile = Import-PowerShellDataFile -LiteralPath $profileFiles[0].FullName
    if ($profile -isnot [hashtable]) { throw "Addon profile '$Name' must contain a hashtable." }

    $required = @('SchemaVersion', 'Name', 'DevCheckoutPath', 'ManifestFileName', 'InitPath', 'LoadCheckPath',
        'Installation', 'RuntimeIdentity', 'ManifestIdentity', 'DiagnosticsSavedVariable', 'MasAddonFolder', 'ESOUI',
        'OfflineTestEntryPoint', 'Capabilities', 'Unsupported')
    foreach ($key in $required) {
        if (-not $profile.ContainsKey($key)) { throw "Addon profile '$Name' is missing required field '$key'." }
    }
    if ($profile.Count -ne $required.Count) {
        $unknown = @($profile.Keys | Where-Object { $_ -notin $required })
        throw "Addon profile '$Name' contains unsupported or ambiguous fields: $($unknown -join ', ')."
    }
    if ($profile.SchemaVersion -ne 1) { throw "Addon profile '$Name' has unsupported SchemaVersion '$($profile.SchemaVersion)'." }
    if ($profile.Name -cne $Name) { throw "Addon profile name '$($profile.Name)' does not exactly match requested name '$Name'." }
    if ($profile.DevCheckoutPath -isnot [string] -or [string]::IsNullOrWhiteSpace($profile.DevCheckoutPath) -or
        -not [System.IO.Path]::IsPathRooted($profile.DevCheckoutPath) -or
        $profile.ManifestFileName -isnot [string] -or [string]::IsNullOrWhiteSpace($profile.ManifestFileName) -or
        $profile.MasAddonFolder -isnot [string] -or [string]::IsNullOrWhiteSpace($profile.MasAddonFolder)) {
        throw "Addon profile '$Name' has an empty, invalid, or non-absolute required path or manifest field."
    }
    if ([System.IO.Path]::IsPathRooted($profile.ManifestFileName) -or
        $profile.ManifestFileName.Contains('..') -or [System.IO.Path]::GetFileName($profile.ManifestFileName) -cne $profile.ManifestFileName) {
        throw "Addon profile '$Name' has an invalid ManifestFileName."
    }
    if ($profile.DevCheckoutPath -match '[*?\[\]]' -or $profile.MasAddonFolder -match '[*?\[\]]') {
        throw "Addon profile '$Name' contains wildcard characters in a path."
    }
    foreach ($groupName in @('Installation', 'RuntimeIdentity', 'ManifestIdentity', 'ESOUI', 'Capabilities', 'Unsupported')) {
        if ($profile[$groupName] -isnot [hashtable]) { throw "Addon profile '$Name' field '$groupName' must be a hashtable." }
    }
    $nestedRequired = @{
        Installation = @('DevName', 'ReleaseName', 'HasDevSplit')
        RuntimeIdentity = @('DevName', 'ReleaseName', 'DevSettingsName', 'ReleaseSettingsName')
        ManifestIdentity = @('DevTitle', 'ReleaseTitle', 'DevSavedVariables', 'ReleaseSavedVariables', 'ExtraSavedVariables')
        ESOUI = @('Supported', 'AddonId')
        Capabilities = @('PackageRelease', 'Publish', 'RuntimeIdentity', 'DevReleaseSplit')
        Unsupported = @('PackageRelease', 'Publish', 'RuntimeIdentity', 'DevReleaseSplit', 'OfflineTestEntryPoint')
    }
    foreach ($groupName in $nestedRequired.Keys) {
        $group = $profile[$groupName]
        foreach ($key in $nestedRequired[$groupName]) {
            if (-not $group.ContainsKey($key)) { throw "Addon profile '$Name' is missing required field '$groupName.$key'." }
        }
        if ($group.Count -ne $nestedRequired[$groupName].Count) {
            $unknown = @($group.Keys | Where-Object { $_ -notin $nestedRequired[$groupName] })
            throw "Addon profile '$Name' has unsupported or ambiguous fields in '$groupName': $($unknown -join ', ')."
        }
    }
    foreach ($field in @('DevName', 'ReleaseName')) {
        if ($profile.Installation[$field] -isnot [string] -or $profile.Installation[$field] -notmatch '^[A-Za-z0-9_-]+$') {
            throw "Addon profile '$Name' has invalid Installation.$field."
        }
    }
    if ($profile.Installation.ReleaseName -cne $Name -or
        $profile.ManifestFileName -cne ($profile.Installation.DevName + '.txt')) {
        throw "Addon profile '$Name' has conflicting addon, installation, or manifest names."
    }
    foreach ($field in @('HasDevSplit')) {
        if ($profile.Installation[$field] -isnot [bool]) { throw "Addon profile '$Name' has invalid Installation.$field." }
    }
    foreach ($field in @('PackageRelease', 'Publish', 'RuntimeIdentity', 'DevReleaseSplit')) {
        if ($profile.Capabilities[$field] -isnot [bool]) { throw "Addon profile '$Name' has invalid Capabilities.$field." }
    }
    if ($profile.ESOUI.Supported -isnot [bool] -or
        ($profile.ESOUI.Supported -and ($profile.ESOUI.AddonId -isnot [int] -or $profile.ESOUI.AddonId -lt 1)) -or
        (-not $profile.ESOUI.Supported -and $null -ne $profile.ESOUI.AddonId)) {
        throw "Addon profile '$Name' has invalid ESOUI publication target."
    }
    if ($profile.Installation.HasDevSplit -ne $profile.Capabilities.DevReleaseSplit -or
        ($profile.Capabilities.PackageRelease -and
            (-not $profile.Capabilities.DevReleaseSplit -or -not $profile.Capabilities.RuntimeIdentity)) -or
        ($profile.Capabilities.RuntimeIdentity -ne $profile.Capabilities.DevReleaseSplit)) {
        throw "Addon profile '$Name' has conflicting DEV/release split capability fields."
    }
    if ($profile.Installation.HasDevSplit -and
        ($profile.RuntimeIdentity.DevName -cne $profile.Installation.DevName -or
         $profile.RuntimeIdentity.ReleaseName -cne $profile.Installation.ReleaseName -or
         $profile.Installation.DevName -ceq $profile.Installation.ReleaseName -or
         $profile.ManifestIdentity.DevTitle -ceq $profile.ManifestIdentity.ReleaseTitle -or
         $profile.ManifestIdentity.DevSavedVariables -ceq $profile.ManifestIdentity.ReleaseSavedVariables)) {
        throw "Addon profile '$Name' has indistinguishable DEV and release identities."
    }
    if (-not $profile.Installation.HasDevSplit -and
        ($profile.Installation.DevName -cne $profile.Installation.ReleaseName -or
         $profile.ManifestIdentity.DevTitle -cne $profile.ManifestIdentity.ReleaseTitle -or
         $profile.ManifestIdentity.DevSavedVariables -cne $profile.ManifestIdentity.ReleaseSavedVariables)) {
        throw "Addon profile '$Name' has conflicting identity fields for a checkout without a DEV/release split."
    }
    if ($profile.Capabilities.Publish -ne $profile.ESOUI.Supported) {
        throw "Addon profile '$Name' has conflicting publication capability fields."
    }
    foreach ($field in @('DevName', 'ReleaseName', 'DevSettingsName', 'ReleaseSettingsName')) {
        $value = $profile.RuntimeIdentity[$field]
        if ($profile.Capabilities.RuntimeIdentity) {
            if ($value -isnot [string] -or $value -notmatch '^[A-Za-z0-9_-]+$') {
                throw "Addon profile '$Name' is missing valid RuntimeIdentity.$field."
            }
        } elseif ($null -ne $value) {
            throw "Addon profile '$Name' must leave unsupported RuntimeIdentity.$field null."
        }
    }
    foreach ($field in @('DevTitle', 'ReleaseTitle', 'DevSavedVariables', 'ReleaseSavedVariables')) {
        $value = $profile.ManifestIdentity[$field]
        if ($value -isnot [string] -or [string]::IsNullOrWhiteSpace($value) -or $value -match '[\r\n]') {
            throw "Addon profile '$Name' has invalid ManifestIdentity.$field."
        }
    }
    if ($profile.ManifestIdentity.DevSavedVariables -notmatch '^[A-Za-z0-9_-]+$' -or
        $profile.ManifestIdentity.ReleaseSavedVariables -notmatch '^[A-Za-z0-9_-]+$' -or
        @($profile.ManifestIdentity.ExtraSavedVariables | Where-Object { $_ -notmatch '^[A-Za-z0-9_-]+$' }).Count -gt 0) {
        throw "Addon profile '$Name' has invalid SavedVariables identifiers."
    }
    if ($profile.ManifestIdentity.ExtraSavedVariables -isnot [array] -or
        @($profile.ManifestIdentity.ExtraSavedVariables | Where-Object { $_ -isnot [string] }).Count -gt 0) {
        throw "Addon profile '$Name' has invalid ManifestIdentity.ExtraSavedVariables."
    }
    $extraSavedVariableSet = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($savedVariable in $profile.ManifestIdentity.ExtraSavedVariables) {
        if (-not $extraSavedVariableSet.Add($savedVariable) -or
            $savedVariable -in @($profile.ManifestIdentity.DevSavedVariables, $profile.ManifestIdentity.ReleaseSavedVariables)) {
            throw "Addon profile '$Name' contains duplicate SavedVariables identifiers."
        }
    }
    if ($profile.DiagnosticsSavedVariable -isnot [string] -or
        $profile.DiagnosticsSavedVariable -cnotin @($profile.ManifestIdentity.ExtraSavedVariables)) {
        throw "Addon profile '$Name' must name a DiagnosticsSavedVariable listed in ManifestIdentity.ExtraSavedVariables."
    }
    if ($profile.Capabilities.PackageRelease -and
        ($null -eq $profile.LoadCheckPath -or [string]::IsNullOrWhiteSpace($profile.LoadCheckPath) -or
         [System.IO.Path]::IsPathRooted($profile.LoadCheckPath) -or $profile.LoadCheckPath.Contains('..'))) {
        throw "Addon profile '$Name' requires a valid relative LoadCheckPath for packaging."
    }
    if (-not $profile.Capabilities.PackageRelease -and $null -ne $profile.LoadCheckPath) {
        throw "Addon profile '$Name' must leave LoadCheckPath null when packaging is unsupported."
    }
    if ($profile.Capabilities.DevReleaseSplit -and
        ($null -eq $profile.InitPath -or [string]::IsNullOrWhiteSpace($profile.InitPath) -or
         [System.IO.Path]::IsPathRooted($profile.InitPath) -or $profile.InitPath.Contains('..'))) {
        throw "Addon profile '$Name' requires a valid relative InitPath for its DEV/release split."
    }
    if (-not $profile.Capabilities.DevReleaseSplit -and $null -ne $profile.InitPath) {
        throw "Addon profile '$Name' must leave InitPath null when there is no DEV/release split."
    }
    if ($null -ne $profile.OfflineTestEntryPoint -and
        ($profile.OfflineTestEntryPoint -isnot [string] -or [System.IO.Path]::IsPathRooted($profile.OfflineTestEntryPoint) -or
         $profile.OfflineTestEntryPoint.Contains('..'))) {
        throw "Addon profile '$Name' has an invalid OfflineTestEntryPoint."
    }
    if (($null -eq $profile.OfflineTestEntryPoint) -ne
        (-not [string]::IsNullOrWhiteSpace($profile.Unsupported.OfflineTestEntryPoint))) {
        throw "Addon profile '$Name' has conflicting offline test entry point metadata."
    }
    foreach ($capability in @('PackageRelease', 'Publish', 'RuntimeIdentity', 'DevReleaseSplit')) {
        if (-not $profile.Capabilities[$capability] -and
            [string]::IsNullOrWhiteSpace($profile.Unsupported[$capability])) {
            throw "Addon profile '$Name' must explain unsupported $capability."
        }
    }
    $profile.ProfilePath = $profileFiles[0].FullName
    $profile.DevCheckoutPath = [System.IO.Path]::GetFullPath($profile.DevCheckoutPath)
    $profile.MasAddonFolder = $profile.MasAddonFolder.Replace('/', '\')
    if ([System.IO.Path]::IsPathRooted($profile.MasAddonFolder) -or $profile.MasAddonFolder.Contains('..')) {
        throw "Addon profile '$Name' has an invalid MasAddonFolder."
    }
    return $profile
}

function Assert-AddonProfileCapability([hashtable]$AddonProfile, [ValidateSet('PackageRelease', 'Publish', 'RuntimeIdentity', 'DevReleaseSplit')][string]$Capability) {
    if ($null -eq $AddonProfile) { throw 'Addon profile is required.' }
    if (-not $AddonProfile.Capabilities[$Capability]) {
        $reason = $AddonProfile.Unsupported[$Capability]
        if ([string]::IsNullOrWhiteSpace($reason)) { $reason = 'required profile inputs are not configured' }
        throw "Addon '$($AddonProfile.Name)' cannot perform ${Capability}: $reason."
    }
}

function Convert-InstallationInit {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][byte[]]$Bytes,
        [Parameter(Mandatory = $true)][ValidateSet('DEV', 'Release')][string]$From,
        [Parameter(Mandatory = $true)][ValidateNotNull()][hashtable]$AddonProfile
    )
    Assert-AddonProfileCapability $AddonProfile 'RuntimeIdentity'
    $encoding = [System.Text.Encoding]::GetEncoding(28591)
    $content = $encoding.GetString($Bytes)
    $values = if ($From -eq 'DEV') {
        @(
            @{ Name = 'Name'; Expected = $AddonProfile.RuntimeIdentity.DevName; Replacement = $AddonProfile.RuntimeIdentity.ReleaseName }
            @{ Name = 'SettingsName'; Expected = $AddonProfile.RuntimeIdentity.DevSettingsName; Replacement = $AddonProfile.RuntimeIdentity.ReleaseSettingsName }
        )
    } else {
        @(
            @{ Name = 'Name'; Expected = $AddonProfile.RuntimeIdentity.ReleaseName; Replacement = $AddonProfile.RuntimeIdentity.DevName }
            @{ Name = 'SettingsName'; Expected = $AddonProfile.RuntimeIdentity.ReleaseSettingsName; Replacement = $AddonProfile.RuntimeIdentity.DevSettingsName }
        )
    }
    foreach ($value in $values) {
        $name, $expected, $replacement = $value.Name, $value.Expected, $value.Replacement
        $assignments = [regex]::Matches($content, "(?m)^[ `t]*$name[ `t]*=")
        $literal = "    $name = `"$expected`","
        $pattern = "(?m)^$([regex]::Escape($literal))(?=\r?$)"
        if ($assignments.Count -ne 1 -or [regex]::Matches($content, $pattern).Count -ne 1) {
            throw "Expected exactly one $From runtime identity assignment: $literal"
        }
        $replacementLine = "    $name = `"$replacement`"," 
        $evaluator = [System.Text.RegularExpressions.MatchEvaluator]{ param($match) $replacementLine }
        $content = [regex]::Replace($content, $pattern, $evaluator)
    }
    return ,$encoding.GetBytes($content)
}

function Get-ReleaseSuiteResult {
    # Reads the common Debug Key result line from an ESO SavedVariables file. The file is external
    # input, so data problems return a failed result with a reason instead of throwing.
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][ValidateNotNull()][hashtable]$AddonProfile,
        [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$SavedVariablesPath,
        [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$ExpectedVersion
    )
    $variable = $AddonProfile.DiagnosticsSavedVariable
    $result = [ordered]@{
        Addon = $AddonProfile.Name; SavedVariablesPath = $SavedVariablesPath; Variable = $variable
        Passed = $false; Reason = $null; Line = $null; Timestamp = $null; Version = $null; PassedCount = $null; Total = $null
    }
    function Fail([string]$Reason) { $result.Reason = $Reason; return [pscustomobject]$result }

    if (-not (Test-Path -LiteralPath $SavedVariablesPath -PathType Leaf)) {
        return Fail "SavedVariables file not found. Reload or log out after the Debug Key run so ESO writes it."
    }
    $content = [System.IO.File]::ReadAllText($SavedVariablesPath)
    $blocks = [regex]::Matches($content, "(?ms)^$([regex]::Escape($variable))[ \t]*=(?<body>.*?)(?=^[A-Za-z_][A-Za-z0-9_]*[ \t]*=|\z)")
    if ($blocks.Count -ne 1) { return Fail "Expected exactly one top-level '$variable' table; found $($blocks.Count)." }
    $suites = [regex]::Matches($blocks[0].Groups['body'].Value, '\["releaseSuite"\]\s*=\s*\{(?<suite>[^{}]*)\}')
    if ($suites.Count -eq 0) { return Fail "releaseSuite is missing from '$variable'; run the Debug Key suite in this installation, then reload or log out." }
    if ($suites.Count -ne 1) { return Fail "Expected exactly one releaseSuite table in '$variable'; found $($suites.Count)." }
    $suite = $suites[0].Groups['suite'].Value
    $reports = [regex]::Matches($suite, '\["testReports"\]\s*=\s*"(?<line>(?:[^"\\\r\n]|\\.)*)"')
    if ($reports.Count -ne 1) {
        if ($suite -match '\["testReports"\]') { return Fail "releaseSuite.testReports is not a single text value." }
        return Fail "releaseSuite.testReports is missing; run the Debug Key suite in this installation."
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
    $counts = [regex]::Match($match.Groups['state'].Value, '^(?<passed>\d+)/(?<total>\d+) tests passed$')
    if (-not $counts.Success) { return Fail "The release suite did not complete: '$($match.Groups['state'].Value)'." }
    $passedCount, $total = [int]0, [int]0
    if (-not [int]::TryParse($counts.Groups['passed'].Value, [ref]$passedCount) -or
        -not [int]::TryParse($counts.Groups['total'].Value, [ref]$total)) {
        return Fail "releaseSuite.testReports has invalid counts: '$line'."
    }
    $result.PassedCount = $passedCount
    $result.Total = $total
    if ($result.Total -lt 1 -or $result.PassedCount -gt $result.Total) { return Fail "releaseSuite.testReports has invalid counts: '$line'." }
    if ($result.Version -cne $ExpectedVersion) {
        return Fail "Result version '$($result.Version)' does not match the candidate version '$ExpectedVersion'."
    }
    if ($result.PassedCount -ne $result.Total) { return Fail "$($result.PassedCount)/$($result.Total) tests passed; every test must pass." }
    $result.Passed = $true
    return [pscustomobject]$result
}