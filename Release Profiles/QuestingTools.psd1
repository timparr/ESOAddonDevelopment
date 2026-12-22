@{
    SchemaVersion = 2
    Name = 'QuestingTools'
    CheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestingTools'
    ManifestFileName = 'QuestingTools.txt'
    InitPath = 'main.lua'
    ManifestIdentity = @{
        Title = 'QuestingTools'
        SavedVariables = @('QuestingTools_SavedVariables', 'QuestingTools_Diagnostics')
    }
    RuntimeIdentity = @{
        Name = 'QuestingTools'
        SettingsName = 'QuestingTools_SavedVariables'
    }
    DiagnosticsSavedVariable = 'QuestingTools_Diagnostics'
    MasAddonFolder = 'AddOns\QuestingTools'
    ESOUI = @{
        Supported = $false
        AddonId = $null
    }
    OfflineTestEntryPoint = 'AddOns\QuestingTools\Tests\Run-QuestingToolsTests.py'
    Capabilities = @{
        PackageRelease = $false
        Publish = $false
    }
    Unsupported = @{
        PackageRelease = 'The addon is a scaffold; its behavior and release suite have not been implemented.'
        Publish = 'No ESOUI listing is configured.'
        OfflineTestEntryPoint = ''
    }
}
