@{
    SchemaVersion = 2
    Name = 'AutoNomNom'
    CheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\AutoNomNom'
    ManifestFileName = 'AutoNomNom.txt'
    InitPath = 'AutoNomNom.lua'
    ManifestIdentity = @{
        Title = 'AutoNomNom'
        SavedVariables = @('AutoNomNom_SavedVariables', 'AutoNomNom_Diagnostics')
    }
    RuntimeIdentity = @{
        Name = 'AutoNomNom'
        SettingsName = 'AutoNomNom_SavedVariables'
    }
    DiagnosticsSavedVariable = 'AutoNomNom_Diagnostics'
    MasAddonFolder = 'AddOns\AutoNomNom'
    ESOUI = @{
        Supported = $true
        AddonId = 4897
    }
    OfflineTestEntryPoint = $null
    Capabilities = @{
        PackageRelease = $true
        Publish = $true
    }
    Unsupported = @{
        PackageRelease = ''
        Publish = ''
        OfflineTestEntryPoint = 'No offline test entry point is configured; the manifest lists only in-game Lua unit tests.'
    }
}
