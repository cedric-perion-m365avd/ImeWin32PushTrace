@{
    RootModule = 'ImeWin32PushTrace.psm1'
    ModuleVersion = '1.0.0'
    GUID = '6f3d2c1a-9b4e-4c7a-8d2f-1a2b3c4d5e6f'
    Author = 'Cédric Périon'
    CompanyName = 'Cédric Périon'
    Copyright = 'Copyright (c) 2026 Cédric Périon. Licence MIT.'
    Description = 'Module PowerShell en lecture seule qui repère dans les journaux locaux de l''Intune Management Extension les marqueurs d''une notification push Win32AppWorkload.'
    PowerShellVersion = '5.1'
    CompatiblePSEditions = @('Desktop', 'Core')
    FunctionsToExport = @('Get-ImeWin32PushTrace', 'Export-ImeWin32PushTraceReport')
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
    PrivateData = @{
        PSData = @{
            Tags = @('Intune', 'IME', 'Win32', 'PushNotification', 'Logs', 'ReadOnly')
        }
    }
}
