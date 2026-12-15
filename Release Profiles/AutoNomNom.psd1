@{
    SchemaVersion = 2
    Name = 'AutoNomNom'
    CheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\AutoNomNom_DEV'
    ManifestFileName = 'AutoNomNom_DEV.txt'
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
        Supported = $false
        AddonId = $null
    }
    OfflineTestEntryPoint = $null
    Capabilities = @{
        PackageRelease = $false
        Publish = $false
    }
    Unsupported = @{
        PackageRelease = 'Packaging not yet configured.'
        Publish = 'ESOUI addon ID is 4897; enable publication once packaging is configured.'
        OfflineTestEntryPoint = 'No offline test entry point is configured; the manifest lists only in-game Lua unit tests.'
    }
}
