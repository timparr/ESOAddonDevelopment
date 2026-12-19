@{
    SchemaVersion = 2
    Name = 'LibTimsUtilities'
    CheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\LibTimsUtilities'
    ManifestFileName = 'LibTimsUtilities.txt'
    InitPath = 'LibTimsUtilities.lua'
    ManifestIdentity = @{
        Title = 'LibTimsUtilities'
        SavedVariables = @('LibTimsUtilities_SavedVariables', 'LibTimsUtilities_Diagnostics')
    }
    RuntimeIdentity = @{
        Name = 'LibTimsUtilities'
        SettingsName = 'LibTimsUtilities_SavedVariables'
    }
    DiagnosticsSavedVariable = 'LibTimsUtilities_Diagnostics'
    MasAddonFolder = 'AddOns\LibTimsUtilities'
    ESOUI = @{
        Supported = $false
        AddonId = $null
    }
    OfflineTestEntryPoint = 'AddOns\LibTimsUtilities\Tests\Run-LibraryTests.py'
    Capabilities = @{
        PackageRelease = $false
        Publish = $false
    }
    Unsupported = @{
        PackageRelease = 'The first release uses a manual package; the release procedure and evidence remain to be agreed.'
        Publish = 'No ESOUI listing ID has been created.'
        OfflineTestEntryPoint = ''
    }
}
