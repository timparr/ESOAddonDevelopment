[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$Addon,
    [Parameter(Mandatory = $true)][ValidateSet('DEV', 'Release')][string]$Installation,
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$ExpectedVersion,
    [string]$SavedVariablesPath,
    [string]$ProfileRoot
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'AddonProfile.ps1')

$profileArguments = @{ Name = $Addon }
if (-not [string]::IsNullOrWhiteSpace($ProfileRoot)) { $profileArguments.ProfileRoot = $ProfileRoot }
$addonProfile = Get-AddonProfile @profileArguments
if ([string]::IsNullOrWhiteSpace($SavedVariablesPath)) {
    $installationName = if ($Installation -eq 'DEV') { $addonProfile.Installation.DevName } else { $addonProfile.Installation.ReleaseName }
    $liveRoot = Split-Path (Split-Path $addonProfile.DevCheckoutPath -Parent) -Parent
    $SavedVariablesPath = Join-Path $liveRoot "SavedVariables\$installationName.lua"
}

$result = Get-ReleaseSuiteResult -AddonProfile $addonProfile -SavedVariablesPath $SavedVariablesPath -ExpectedVersion $ExpectedVersion
$result
if (-not $result.Passed) {
    Write-Error "Release-suite result for $Addon ($Installation) does not pass: $($result.Reason)" -ErrorAction Continue
    exit 1
}
