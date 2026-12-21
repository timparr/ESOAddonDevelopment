$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'AddonProfile.ps1')
$assertions = 0
function Assert([bool]$ok, [string]$message) {
    if (!$ok) {
        throw "ASSERTION FAILED: $message"
    }
    $script:assertions++
}
$root = Join-Path ([IO.Path]::GetTempPath()) ('suite-result-' + [guid]::NewGuid().ToString('N'))
try {
    $null = New-Item -ItemType Directory -Path $root
    $checkout = Join-Path $root 'live\AddOns\InventoryCompanion_DEV'
    $saved = Join-Path $root 'live\SavedVariables'
    $tools = Join-Path $root 'Tools'
    $profiles = Join-Path $root 'Profiles'
    $null = New-Item -ItemType Directory -Path $checkout, $saved, $tools, $profiles -Force
    Copy-Item (Join-Path $PSScriptRoot 'AddonProfile.ps1') $tools
    Copy-Item (Join-Path $PSScriptRoot 'Read-ReleaseSuiteResult.ps1') $tools
    $profileText = @"
@{
    SchemaVersion = 2
    Name = 'InventoryCompanion'
    CheckoutPath = '$checkout'
    ManifestFileName = 'InventoryCompanion_DEV.txt'
    InitPath = 'Core\Init.lua'
    ManifestIdentity = @{
        Title = 'InventoryCompanion'
        SavedVariables = @('InventoryCompanion_SavedVariables', 'InventoryCompanion_Diagnostics')
    }
    RuntimeIdentity = @{
        Name = 'InventoryCompanion'
        SettingsName = 'InventoryCompanion_SavedVariables'
    }
    DiagnosticsSavedVariable = 'InventoryCompanion_Diagnostics'
    MasAddonFolder = 'AddOns\InventoryCompanion'
    ESOUI = @{
        Supported = `$true
        AddonId = 4997
    }
    OfflineTestEntryPoint = 'AddOns\InventoryCompanion\Tests\\Run-RuleTests.py'
    Capabilities = @{
        PackageRelease = `$true
        Publish = `$true
    }
    Unsupported = @{
        PackageRelease = ''
        Publish = ''
        OfflineTestEntryPoint = ''
    }
}
"@
    [IO.File]::WriteAllText((Join-Path $profiles 'InventoryCompanion.psd1'), $profileText, [Text.UTF8Encoding]::new($false))
    $profile = Get-AddonProfile -Name InventoryCompanion -ProfileRoot $profiles
    Assert ($profile.SchemaVersion -eq 2) 'Valid v2 profile was not loaded.'
    function SavedText([string]$variable, [string]$line, [string]$reviewId) {
        $reviewIdLine = ''
        if ($PSBoundParameters.ContainsKey('reviewId')) {
            $reviewIdLine = '  ["testReportsReviewId"] = "' + $reviewId + '",'
        }
        @"
$variable =
{
 ["releaseSuite"] =
 {
  $reviewIdLine
  ["testReports"] = "$line",
 },
}
"@
    }
    $good = Join-Path $saved 'InventoryCompanion_DEV.lua'
    $passingSuite = SavedText 'InventoryCompanion_Diagnostics' '1765843200 | 1.10.1 | 628/628 tests passed'
    [IO.File]::WriteAllText($good, $passingSuite, [Text.UTF8Encoding]::new($false))
    $result = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath $good -ExpectedVersion '1.10.1'
    Assert $result.Passed 'Complete matching result must pass.'
    Assert ($result.PassedCount -eq 628 -and $result.Total -eq 628) 'Parsed counts are wrong.'
    Assert ($null -eq $result.RuntimeApiVersion) 'A legacy result without API metadata must remain compatible.'
    [IO.File]::WriteAllText($good, (SavedText 'InventoryCompanion_Diagnostics' '1765843200 | 1.10.1 | 2/2 tests passed | COMPLETE' 'review-123'), [Text.UTF8Encoding]::new($false))
    $explicitComplete = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath $good -ExpectedVersion '1.10.1'
    Assert ($explicitComplete.Passed -and $explicitComplete.PassedCount -eq 2) 'Explicit COMPLETE result must pass.'
    [IO.File]::WriteAllText($good, (SavedText 'InventoryCompanion_Diagnostics' '1765843200 | 1.10.1 | 2/2 tests passed | COMPLETE'), [Text.UTF8Encoding]::new($false))
    $missingReviewId = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath $good -ExpectedVersion '1.10.1'
    Assert (!$missingReviewId.Passed -and $missingReviewId.Reason.Contains('testReportsReviewId')) 'Explicit COMPLETE without a report ID must fail.'
    [IO.File]::WriteAllText($good, (SavedText 'InventoryCompanion_Diagnostics' '1765843200 | 1.10.1 | 2/2 tests passed | COMPLETE' ''), [Text.UTF8Encoding]::new($false))
    $malformedReviewId = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath $good -ExpectedVersion '1.10.1'
    Assert (!$malformedReviewId.Passed -and $malformedReviewId.Reason.Contains('testReportsReviewId')) 'Explicit COMPLETE with an empty report ID must fail.'
    $numericReviewIdText = (SavedText 'InventoryCompanion_Diagnostics' '1765843200 | 1.10.1 | 2/2 tests passed | COMPLETE' 'review-123').Replace(
        '["testReportsReviewId"] = "review-123",', '["testReportsReviewId"] = 42,')
    [IO.File]::WriteAllText($good, $numericReviewIdText, [Text.UTF8Encoding]::new($false))
    $numericReviewId = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath $good -ExpectedVersion '1.10.1'
    Assert (!$numericReviewId.Passed -and $numericReviewId.Reason.Contains('testReportsReviewId')) 'Explicit COMPLETE with a non-string report ID must fail.'
    $nestedSuite = @"
InventoryCompanion_Diagnostics =
{
 ["releaseSuite"] =
 {
  ["testEntries"] =
  {
   ["guidedTestLists"] =
   {
    [1] = { ["id"] = "messaging", ["guidedTests"] = { [1] = { ["label"] = "Brace { example }" } } },
   },
   ["uiTriggers"] = { [1] = { ["id"] = "picker" } },
  },
  ["unitSuite"] =
  {
   ["reviewId"] = "review-123",
   ["failures"] = {},
  },
  ["guidedTestLists"] =
  {
   ["messaging"] = { ["reviewId"] = "review-123", ["failures"] = {} },
  },
  ["testReports"] = "1765843200 | 1.10.1 | 2/2 tests passed",
  ["testReportsApiVersion"] = 101051,
 },
}
"@
    [IO.File]::WriteAllText($good, $nestedSuite, [Text.UTF8Encoding]::new($false))
    $nestedResult = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath $good -ExpectedVersion '1.10.1'
    Assert ($nestedResult.Passed -and $nestedResult.PassedCount -eq 2 -and $nestedResult.Total -eq 2 -and $nestedResult.RuntimeApiVersion -eq 101051) 'Contract-shaped nested releaseSuite must expose its runtime API version.'
    $detailsBlock = ' ["unitTestResults"] = { ["tests"] = { [1] = { ["detail"] = "brace { and [\"releaseSuite\"] = { plus \\ path" } } },'
    $suiteBlock = ' ["releaseSuite"] = { ["testReports"] = "1765843200 | 1.10.1 | 628/628 tests passed", },'
    foreach ($body in @(("$detailsBlock`n$suiteBlock"), ("$suiteBlock`n$detailsBlock"))) {
        $withDetails = "InventoryCompanion_Diagnostics =`n{`n$body`n}`n"
        [IO.File]::WriteAllText($good, $withDetails, [Text.UTF8Encoding]::new($false))
        $parsed = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath $good -ExpectedVersion '1.10.1'
        Assert ($parsed.Passed -and $parsed.Total -eq 628 -and $parsed.Timestamp -eq 1765843200) 'Separate details must not affect summary parsing.'
    }
    [IO.File]::WriteAllText($good, $passingSuite, [Text.UTF8Encoding]::new($false))
    $default = & (Join-Path $tools 'Read-ReleaseSuiteResult.ps1') -Addon InventoryCompanion -ProfileRoot $profiles -ExpectedVersion '1.10.1'
    Assert $default.Passed 'Wrapper default SavedVariables path must use CheckoutPath leaf.'
    foreach ($case in @(
            @{
                Text   ='IN PROGRESS'
                Reason ='did not complete'
            }, @{
                Text   ='627/628 tests passed'
                Reason ='every test must pass'
            }, @{
                Text   ='627/628 tests passed | COMPLETE'
                Reason ='every test must pass'
            }, @{
                Text   ='1765843200 | 1.10.0 | 1/1 tests passed'
                Reason ='does not match'
            }, @{
                Text   ='0/0 tests passed'
                Reason ='invalid counts'
            })) {
        $line = if ($case.Text -match '^\d+ \|') {
            $case.Text
        }
        else {
            "1765843200 | 1.10.1 | $($case.Text)"
        }
        $savedText = if ($line -match '\| COMPLETE$') {
            SavedText 'InventoryCompanion_Diagnostics' $line 'review-123'
        }
        else {
            SavedText 'InventoryCompanion_Diagnostics' $line
        }
        [IO.File]::WriteAllText($good, $savedText, [Text.UTF8Encoding]::new($false))
        $bad = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath $good -ExpectedVersion '1.10.1'
        Assert (!$bad.Passed -and $bad.Reason.Contains($case.Reason)) "Expected rejection: $($case.Text)"
    }
    $malformedApi = @"
InventoryCompanion_Diagnostics =
{
 ["releaseSuite"] =
 {
  ["testReports"] = "1765843200 | 1.10.1 | 1/1 tests passed",
  ["testReportsApiVersion"] = "101051",
 },
}
"@
    [IO.File]::WriteAllText($good, $malformedApi, [Text.UTF8Encoding]::new($false))
    $badApi = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath $good -ExpectedVersion '1.10.1'
    Assert (!$badApi.Passed -and $badApi.Reason.Contains('testReportsApiVersion')) 'Malformed API metadata must fail clearly.'
    $other = Join-Path $root 'other.lua'
    [IO.File]::WriteAllText($other, (SavedText 'AutoNomNom_Diagnostics' '1 | 1.10.1 | 1/1 tests passed'), [Text.UTF8Encoding]::new($false))
    $missing = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath $other -ExpectedVersion '1.10.1'
    Assert (!$missing.Passed) 'Another addon diagnostics variable must not pass.'
    $missing = Get-ReleaseSuiteResult -AddonProfile $profile -SavedVariablesPath (Join-Path $root 'absent.lua') -ExpectedVersion '1.10.1'
    Assert (!$missing.Passed -and $missing.Reason.Contains('not found')) 'Missing SavedVariables must fail.'
    $readResultPath = Join-Path $tools 'Read-ReleaseSuiteResult.ps1'
    $missingSavedVariablesPath = Join-Path $root 'absent.lua'
    $failureArguments = @{
        Addon = 'InventoryCompanion'
        ProfileRoot = $profiles
        ExpectedVersion = '1.10.1'
        SavedVariablesPath = $missingSavedVariablesPath
    }
    $fail = & pwsh -NoProfile -File $readResultPath @failureArguments 2>&1
    Assert ($LASTEXITCODE -eq 1) 'Wrapper must return exit 1 for failed result.'
    Write-Output "Release-suite result tests passed: $assertions assertions."
}
finally {
    Remove-Item -LiteralPath $root -Recurse -Force
}
