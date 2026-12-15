[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$Addon,
    [Parameter(Mandatory = $true)][ValidateNotNullOrEmpty()][string]$ExpectedVersion,
    [string]$SavedVariablesPath,
    [string]$ProfileRoot
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'AddonProfile.ps1')
$profileArguments = @{
    Name = $Addon
}
if (-not [string]::IsNullOrWhiteSpace($ProfileRoot)) {
    $profileArguments.ProfileRoot = $ProfileRoot
}
$addonProfile = Get-AddonProfile @profileArguments
if ([string]::IsNullOrWhiteSpace($SavedVariablesPath)) {
    $liveRoot = Split-Path (Split-Path $addonProfile.CheckoutPath -Parent) -Parent
    $SavedVariablesPath = Join-Path $liveRoot "SavedVariables\$(Split-Path $addonProfile.CheckoutPath -Leaf).lua"
}
$result = Get-ReleaseSuiteResult -AddonProfile $addonProfile -SavedVariablesPath $SavedVariablesPath -ExpectedVersion $ExpectedVersion
$result
if (-not $result.Passed) {
    Write-Error "Release-suite result for $Addon does not pass: $($result.Reason)" -ErrorAction Continue
    exit 1
}
