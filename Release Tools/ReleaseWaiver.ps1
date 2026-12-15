function Test-HotfixReleaseWaiver([string]$Content) {
    return $Content -match '(?m)^# Hotfix Release Waiver\s*$'
}
. (Join-Path $PSScriptRoot 'AddonProfile.ps1')

function Assert-HotfixRuntimeIdentity([string]$Content, [hashtable]$AddonProfile) {
    $expected = Get-RuntimeIdentity $AddonProfile
    if ($Content -notmatch "(?m)^UAT runtime identity: $([regex]::Escape($expected))\s*$") {
        throw 'Hotfix UAT runtime identity does not match the checkout runtime files.'
    }
}
function Assert-HotfixReleaseWaiver(
    [string]$Content,
    [string]$Version,
    [ValidateSet('Freeze', 'Publish')][string]$Phase,
    [Parameter(Mandatory = $true)][hashtable]$AddonProfile
) {
    if (-not (Test-HotfixReleaseWaiver $Content)) {
        throw 'Release document is not a Hotfix Release Waiver.'
    }
    foreach ($field in @('Waiver authorized by: @Tim-P', 'Full standards review: SKIPPED',
            'Waiver scope: Skip the full release standards review for this hotfix only.', 'Publication approval: NOT GRANTED')) {
        if ($Content -notmatch "(?m)^$([regex]::Escape($field))\s*$") {
            throw "Hotfix waiver must contain '$field'."
        }
    }
    foreach ($field in @('Hotfix reason', 'Source identity')) {
        $match = [regex]::Match($Content, "(?m)^$([regex]::Escape($field)): (?<value>.+\S)\s*$")
        if (-not $match.Success -or $match.Groups['value'].Value -match '<[^>]+>') {
            throw "Hotfix waiver must identify '$field'."
        }
    }
    if ($Content -notmatch "(?m)^Release version: $([regex]::Escape($Version))\s*$") {
        throw "Hotfix waiver must identify release version $Version."
    }
    $authorizedAt = [regex]::Match($Content, '(?m)^Waiver authorized \(UTC\): (\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z)\s*$')
    $parsedAuthorization = [datetime]::MinValue
    $hasValidAuthorizationTimestamp = $authorizedAt.Success -and
        [datetime]::TryParseExact(
            $authorizedAt.Groups[1].Value,
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            [System.Globalization.CultureInfo]::InvariantCulture,
            [System.Globalization.DateTimeStyles]::AssumeUniversal,
            [ref]$parsedAuthorization
        )
    if (-not $hasValidAuthorizationTimestamp) {
        throw 'Hotfix waiver must contain a valid authorization timestamp in UTC.'
    }
    $requiredStatus = if ($Phase -eq 'Freeze') {
        'Authorized'
    }
    else {
        'Package Verified'
    }
    if ($Content -notmatch "(?m)^Status: \[Hotfix Waiver - $([regex]::Escape($requiredStatus))\]\s*$") {
        throw "Hotfix waiver status must be [$requiredStatus] for this release action."
    }
    if ($Phase -eq 'Freeze') {
        if ($Content -notmatch '(?m)^Release commit: <filled at freeze>\s*$') {
            throw 'Hotfix waiver must contain the Release commit placeholder before Freeze.'
        }
    }
    elseif ($Content -notmatch '(?m)^Release commit: [0-9a-f]{40,64}\s*$') {
        throw 'Hotfix waiver must identify the reviewed release commit.'
    }
    $syntheticRate = [regex]::Match(
        $Content,
        '(?m)^Focused synthetic tests: (\d+)/(\d+) passed\s*$'
    )
    if (-not $syntheticRate.Success -or
        $syntheticRate.Groups[1].Value -ne $syntheticRate.Groups[2].Value -or
        [int]$syntheticRate.Groups[2].Value -lt 1) {
        throw 'Hotfix waiver must record a passing focused synthetic-test rate.'
    }
    $diagnostic = [regex]::Match($Content, "(?m)^Diagnostic: (\d+)/(\d+) passed; runtime version=$([regex]::Escape($Version))\s*$")
    if (-not $diagnostic.Success -or
        $diagnostic.Groups[1].Value -ne $diagnostic.Groups[2].Value -or
        [int]$diagnostic.Groups[2].Value -lt 1) {
        throw 'Hotfix waiver must identify passing diagnostic results and their evidence.'
    }
    if ($Content -notmatch '(?m)^UAT runtime identity: [A-F0-9]{64}\s*$') {
        throw 'Hotfix waiver must identify the runtime source used for UAT.'
    }
    $evidence = [regex]::Match($Content, '(?m)^Diagnostic evidence: (.+\S)\s*$')
    if (-not $evidence.Success) {
        throw 'Hotfix waiver must identify diagnostic evidence.'
    }
    $root = $AddonProfile.CheckoutPath
    $rootPrefix = [System.IO.Path]::GetFullPath($root).TrimEnd('\') + '\'
    $relative = $evidence.Groups[1].Value.Trim().Replace('/', '\')
    if ([System.IO.Path]::IsPathRooted($relative)) {
        throw 'Hotfix diagnostic evidence must be a repository-relative path.'
    }
    $evidencePath = [System.IO.Path]::GetFullPath((Join-Path $root $relative))
    $evidenceIsInsideCheckout = $evidencePath.StartsWith(
        $rootPrefix,
        [System.StringComparison]::OrdinalIgnoreCase
    )
    $evidenceExists = Test-Path -LiteralPath $evidencePath -PathType Leaf
    if (-not $evidenceIsInsideCheckout -or -not $evidenceExists) {
        throw 'Hotfix diagnostic evidence file was not found inside the add-on checkout.'
    }
    if ($Content -notmatch '(?m)^UAT report: .+\S\s*$' -or $Content -match '(?m)^UAT report: (?:PENDING|<)') {
        throw 'Hotfix waiver must record actual UAT results before Freeze.'
    }
    if ($Phase -eq 'Freeze') {
        if ($Content -notmatch '(?m)^Package verification: PENDING \(Freeze has not run\)\s*$') {
            throw 'Hotfix waiver package verification must remain pending until Freeze.'
        }
    }
    elseif ($Content -notmatch '(?m)^Package verification: PASS — Freeze verified the package\.\s*$') {
        throw 'Hotfix waiver must record successful package verification before publication.'
    }
}
function Complete-HotfixReleaseWaiver([string]$Content, [string]$Version, [string]$ReviewedCommit, [hashtable]$AddonProfile) {
    Assert-HotfixReleaseWaiver $Content $Version 'Freeze' $AddonProfile
    $completed = [regex]::Replace($Content, '(?m)^Status: \[Hotfix Waiver - Authorized\]\s*$', 'Status: [Hotfix Waiver - Package Verified]')
    $completed = [regex]::Replace($completed, '(?m)^Release commit: <filled at freeze>\s*$', "Release commit: $ReviewedCommit")
    $pendingPackageVerification = '(?m)^Package verification: PENDING \(Freeze has not run\)\s*$'
    $passedPackageVerification = 'Package verification: PASS — Freeze verified the package.'
    $completed = [regex]::Replace(
        $completed,
        $pendingPackageVerification,
        $passedPackageVerification
    )
    if ($completed -eq $Content) {
        throw 'Hotfix waiver package verification could not be completed.'
    }
    Assert-HotfixReleaseWaiver $completed $Version 'Publish' $AddonProfile
    return $completed
}
