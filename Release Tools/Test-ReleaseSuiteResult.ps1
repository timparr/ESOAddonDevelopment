$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'AddonProfile.ps1')

$script:assertions = 0
function Assert([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw "ASSERTION FAILED: $Message" }
    $script:assertions++
}

$fixture = Join-Path ([System.IO.Path]::GetTempPath()) ("release-suite-test-" + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $fixture
try {
    $ic = Get-AddonProfile -Name InventoryCompanion
    $nom = Get-AddonProfile -Name AutoNomNom

    function Write-SavedVariables([string]$Name, [string]$Content) {
        $path = Join-Path $fixture "$Name.lua"
        [System.IO.File]::WriteAllText($path, $Content.Replace("`r`n", "`n").Replace("`n", "`r`n"))
        return $path
    }
    function Diagnostics([string]$Variable, [string]$Suite) {
        return @"
InventoryCompanion_SavedVariables_dev =
{
    ["Default"] =
    {
        ["releaseSuite"] =
        {
            ["testReports"] = "1 | 9.9.9 | 1/1 tests passed",
        },
    },
}
$Variable =
{
    ["schemaVersion"] = 4,
    ["events"] =
    {
    },
$Suite
}
"@
    }
    function Suite([string]$Line) { return "    [`"releaseSuite`"] =`n    {`n        [`"testReports`"] = `"$Line`",`n    }," }
    function Check([hashtable]$AddonProfile, [string]$Content, [string]$Version) {
        $path = Write-SavedVariables ([guid]::NewGuid().ToString('N')) $Content
        return Get-ReleaseSuiteResult -AddonProfile $AddonProfile -SavedVariablesPath $path -ExpectedVersion $Version
    }

    $pass = Check $ic (Diagnostics 'InventoryCompanion_Diagnostics' (Suite '1765843200 | 1.10.1 | 628/628 tests passed')) '1.10.1'
    Assert $pass.Passed "A complete matching IC result must pass: $($pass.Reason)"
    Assert ($pass.Timestamp -eq 1765843200 -and $pass.PassedCount -eq 628 -and $pass.Total -eq 628) 'The result fields were not parsed.'

    $nomPass = Check $nom (Diagnostics 'AutoNomNom_Diagnostics' (Suite '1765843200 | 1.00 | 10/10 tests passed')) '1.00'
    Assert $nomPass.Passed "A complete matching NOM result must pass: $($nomPass.Reason)"
    $crossAddon = Check $nom (Diagnostics 'InventoryCompanion_Diagnostics' (Suite '1765843200 | 1.00 | 10/10 tests passed')) '1.00'
    Assert (-not $crossAddon.Passed -and $crossAddon.Reason -match "exactly one top-level 'AutoNomNom_Diagnostics'") 'Another addon''s result must not satisfy the selected addon.'

    $cases = @(
        @{ Name = 'in progress'; Suite = (Suite '1765843200 | 1.10.1 | IN PROGRESS'); Version = '1.10.1'; Reason = 'did not complete' }
        @{ Name = 'failed'; Suite = (Suite '1765843200 | 1.10.1 | 627/628 tests passed'); Version = '1.10.1'; Reason = '627/628 tests passed; every test must pass' }
        @{ Name = 'mismatched candidate'; Suite = (Suite '1765843200 | 1.10.0 | 628/628 tests passed'); Version = '1.10.1'; Reason = "does not match the candidate version '1.10.1'" }
        @{ Name = 'malformed'; Suite = (Suite 'tests passed'); Version = '1.10.1'; Reason = 'malformed' }
        @{ Name = 'zero total'; Suite = (Suite '1765843200 | 1.10.1 | 0/0 tests passed'); Version = '1.10.1'; Reason = 'invalid counts' }
        @{ Name = 'too many passed'; Suite = (Suite '1765843200 | 1.10.1 | 3/2 tests passed'); Version = '1.10.1'; Reason = 'invalid counts' }
        @{ Name = 'oversized count'; Suite = (Suite '1765843200 | 1.10.1 | 2147483648/2147483648 tests passed'); Version = '1.10.1'; Reason = 'invalid counts' }
        @{ Name = 'oversized timestamp'; Suite = (Suite '99999999999999999999 | 1.10.1 | 1/1 tests passed'); Version = '1.10.1'; Reason = 'out-of-range timestamp' }
        @{ Name = 'missing line'; Suite = "    [`"releaseSuite`"] =`n    {`n    },"; Version = '1.10.1'; Reason = 'testReports is missing' }
        @{ Name = 'non-text line'; Suite = "    [`"releaseSuite`"] =`n    {`n        [`"testReports`"] = 5,`n    },"; Version = '1.10.1'; Reason = 'not a single text value' }
        @{ Name = 'missing suite'; Suite = ''; Version = '1.10.1'; Reason = 'releaseSuite is missing' }
        @{ Name = 'duplicate suite'; Suite = (Suite '1 | 1.10.1 | 1/1 tests passed') + "`n    [`"other`"] =`n    {`n" + (Suite '2 | 1.10.1 | 1/1 tests passed') + "`n    },"; Version = '1.10.1'; Reason = 'found 2' }
    )
    foreach ($case in $cases) {
        $result = Check $ic (Diagnostics 'InventoryCompanion_Diagnostics' $case.Suite) $case.Version
        Assert (-not $result.Passed) "The $($case.Name) result must not pass."
        Assert ($result.Reason -match [regex]::Escape($case.Reason)) "The $($case.Name) result gave the wrong reason: $($result.Reason)"
    }

    $missingFile = Get-ReleaseSuiteResult -AddonProfile $ic -SavedVariablesPath (Join-Path $fixture 'absent.lua') -ExpectedVersion '1.10.1'
    Assert (-not $missingFile.Passed -and $missingFile.Reason -match 'not found') 'A missing SavedVariables file must not pass.'

    $wrapper = Join-Path $PSScriptRoot 'Read-ReleaseSuiteResult.ps1'
    $passPath = Write-SavedVariables 'wrapper-pass' (Diagnostics 'InventoryCompanion_Diagnostics' (Suite '1765843200 | 1.10.1 | 628/628 tests passed'))
    $null = & pwsh -NoProfile -File $wrapper -Addon InventoryCompanion -Installation Release -ExpectedVersion '1.10.1' -SavedVariablesPath $passPath
    Assert ($LASTEXITCODE -eq 0) 'The wrapper must succeed for a passing result.'
    $failPath = Write-SavedVariables 'wrapper-fail' (Diagnostics 'InventoryCompanion_Diagnostics' (Suite '1765843200 | 1.10.1 | IN PROGRESS'))
    $null = & pwsh -NoProfile -File $wrapper -Addon InventoryCompanion -Installation Release -ExpectedVersion '1.10.1' -SavedVariablesPath $failPath 2>&1
    Assert ($LASTEXITCODE -eq 1) 'The wrapper must fail for an incomplete result.'

    $profileRoot = Join-Path $fixture 'Profiles'
    $null = New-Item -ItemType Directory -Path $profileRoot
    $profileText = [System.IO.File]::ReadAllText($ic.ProfilePath).Replace("DiagnosticsSavedVariable = 'InventoryCompanion_Diagnostics'", "DiagnosticsSavedVariable = 'Unlisted_Diagnostics'")
    [System.IO.File]::WriteAllText((Join-Path $profileRoot 'InventoryCompanion.psd1'), $profileText)
    $rejected = $false
    try { $null = Get-AddonProfile -Name InventoryCompanion -ProfileRoot $profileRoot } catch { $rejected = $_.Exception.Message -match 'DiagnosticsSavedVariable' }
    Assert $rejected 'A diagnostics variable missing from the manifest SavedVariables must be rejected.'

    Write-Output "Release-suite result tests passed: $script:assertions assertions."
} finally {
    Remove-Item -LiteralPath $fixture -Recurse -Force
}
