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
        Supported = $true
        AddonId = 5263
    }
    OfflineTestEntryPoint = 'AddOns\LibTimsUtilities\Tests\Run-LibraryTests.py'
    Capabilities = @{
        PackageRelease = $true
        Publish = $true
    }
    Unsupported = @{
        PackageRelease = ''
        Publish = ''
        OfflineTestEntryPoint = ''
    }
}
