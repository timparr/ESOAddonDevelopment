@{
    SchemaVersion = 1
    Name = 'InventoryCompanion'
    DevCheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\InventoryCompanion_DEV'
    ManifestFileName = 'InventoryCompanion_DEV.txt'
    LoadCheckPath = 'Core\LoadCheck.lua'
    InitPath = 'Core\Init.lua'
    Installation = @{
        DevName = 'InventoryCompanion_DEV'
        ReleaseName = 'InventoryCompanion'
        HasDevSplit = $true
    }
    RuntimeIdentity = @{
        DevName = 'InventoryCompanion_DEV'
        ReleaseName = 'InventoryCompanion'
        DevSettingsName = 'InventoryCompanion_SavedVariables_dev'
        ReleaseSettingsName = 'InventoryCompanion_SavedVariables'
    }
    ManifestIdentity = @{
        DevTitle = 'InventoryCompanion [DEV]'
        ReleaseTitle = 'InventoryCompanion'
        DevSavedVariables = 'InventoryCompanion_SavedVariables_dev'
        ReleaseSavedVariables = 'InventoryCompanion_SavedVariables'
        ExtraSavedVariables = @('InventoryCompanion_Diagnostics')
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
        RuntimeIdentity = $true
        DevReleaseSplit = $true
    }
    Unsupported = @{
        PackageRelease = ''
        RuntimeIdentity = ''
        DevReleaseSplit = ''
        Publish = ''
        OfflineTestEntryPoint = ''
    }
}
