@{
    SchemaVersion = 1
    Name = 'AutoNomNom'
    DevCheckoutPath = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\AutoNomNom_DEV'
    ManifestFileName = 'AutoNomNom_DEV.txt'
    LoadCheckPath = $null
    InitPath = 'AutoNomNom.lua'
    Installation = @{
        DevName = 'AutoNomNom_DEV'
        ReleaseName = 'AutoNomNom'
        HasDevSplit = $true
    }
    RuntimeIdentity = @{
        DevName = 'AutoNomNom_DEV'
        ReleaseName = 'AutoNomNom'
        DevSettingsName = 'AutoNomNom_SavedVariables_dev'
        ReleaseSettingsName = 'AutoNomNom_SavedVariables'
    }
    ManifestIdentity = @{
        DevTitle = 'AutoNomNom [DEV]'
        ReleaseTitle = 'AutoNomNom'
        DevSavedVariables = 'AutoNomNom_SavedVariables_dev'
        ReleaseSavedVariables = 'AutoNomNom_SavedVariables'
        ExtraSavedVariables = @('AutoNomNom_Diagnostics')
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
        RuntimeIdentity = $true
        DevReleaseSplit = $true
    }
    Unsupported = @{
        PackageRelease = 'No load-check file, release working area, or version-management contract is configured.'
        RuntimeIdentity = ''
        DevReleaseSplit = ''
        Publish = 'No ESOUI addon ID is known.'
        OfflineTestEntryPoint = 'No offline test entry point is configured; the manifest lists only in-game Lua unit tests.'
    }
}
