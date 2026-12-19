@{
    SchemaVersion = 2
    Name = 'AssistantsAndMore'
    CheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\AssistantsAndMore'
    ManifestFileName = 'AssistantsAndMore.txt'
    InitPath = 'main.lua'
    ManifestIdentity = @{
        Title = 'AssistantsAndMore'
        SavedVariables = @('AssistantsAndMore_SavedVariables', 'AssistantsAndMore_Diagnostics')
    }
    RuntimeIdentity = @{
        Name = 'AssistantsAndMore'
        SettingsName = 'AssistantsAndMore_SavedVariables'
    }
    DiagnosticsSavedVariable = 'AssistantsAndMore_Diagnostics'
    MasAddonFolder = 'AddOns\AssistantsAndMore'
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
        PackageRelease = 'The addon is a scaffold; its behavior and release suite have not been implemented.'
        Publish = 'No ESOUI listing is configured.'
        OfflineTestEntryPoint = 'The addon has no behavior or offline tests yet.'
    }
}
