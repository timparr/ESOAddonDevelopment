@{
    SchemaVersion = 2
    Name = 'TimsPrivateTestSuite'
    CheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\TimsPrivateTestSuite'
    ManifestFileName = 'TimsPrivateTestSuite.txt'
    InitPath = 'main.lua'
    ManifestIdentity = @{
        Title = 'TimsPrivateTestSuite'
        SavedVariables = @('TimsPrivateTestSuite_SavedVariables', 'TimsPrivateTestSuite_Diagnostics')
    }
    RuntimeIdentity = @{
        Name = 'TimsPrivateTestSuite'
        SettingsName = 'TimsPrivateTestSuite_SavedVariables'
    }
    DiagnosticsSavedVariable = 'TimsPrivateTestSuite_Diagnostics'
    MasAddonFolder = 'AddOns\TimsPrivateTestSuite'
    ESOUI = @{
        Supported = $false
        AddonId = $null
    }
    OfflineTestEntryPoint = 'AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py'
    Capabilities = @{
        PackageRelease = $false
        Publish = $false
    }
    Unsupported = @{
        PackageRelease = 'This private test addon is not configured for packaging.'
        Publish = 'This is a private test addon, not an ESOUI release.'
        OfflineTestEntryPoint = ''
    }
}
