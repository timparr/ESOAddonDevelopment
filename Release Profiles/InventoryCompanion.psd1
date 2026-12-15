@{
    SchemaVersion = 2
    Name = 'InventoryCompanion'
    CheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\InventoryCompanion_DEV'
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
        Supported = $true
        AddonId = 4997
    }
    OfflineTestEntryPoint = 'AddOns\InventoryCompanion\Tests\Run-RuleTests.py'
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
