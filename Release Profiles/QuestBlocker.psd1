@{
    SchemaVersion = 2
    Name = 'QuestBlocker'
    CheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestBlocker'
    ManifestFileName = 'QuestBlocker.txt'
    InitPath = 'main.lua'
    ManifestIdentity = @{
        Title = 'QuestBlocker'
        SavedVariables = @('QuestBlocker_SavedVariables', 'QuestBlocker_Diagnostics')
    }
    RuntimeIdentity = @{
        Name = 'QuestBlocker'
        SettingsName = 'QuestBlocker_SavedVariables'
    }
    DiagnosticsSavedVariable = 'QuestBlocker_Diagnostics'
    MasAddonFolder = 'AddOns\QuestBlocker'
    ESOUI = @{
        Supported = $false
        AddonId = $null
    }
    OfflineTestEntryPoint = 'AddOns\QuestBlocker\Tests\Run-QuestBlockerTests.py'
    Capabilities = @{
        PackageRelease = $false
        Publish = $false
    }
    Unsupported = @{
        PackageRelease = 'The initial release is planned as a manual upload.'
        Publish = 'No ESOUI listing is configured.'
        OfflineTestEntryPoint = ''
    }
}
