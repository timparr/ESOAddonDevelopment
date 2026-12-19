@{
    SchemaVersion = 2
    Name = 'FlobotsBlameGame'
    CheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\FlobotsBlameGame'
    ManifestFileName = 'FlobotsBlameGame.txt'
    InitPath = 'FlobotsBlameGame_Init.lua'
    ManifestIdentity = @{
        Title = 'Flobot''s Blame Game'
        SavedVariables = @('FlobotsBlameGame_SavedVariables', 'FlobotsBlameGame_Diagnostics')
    }
    RuntimeIdentity = @{
        Name = 'FlobotsBlameGame'
        SettingsName = 'FlobotsBlameGame_SavedVariables'
    }
    DiagnosticsSavedVariable = 'FlobotsBlameGame_Diagnostics'
    MasAddonFolder = 'AddOns\FlobotsBlameGame'
    ESOUI = @{
        Supported = $true
        AddonId = 4920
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
