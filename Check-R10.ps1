# Read-only. Run in Windows PowerShell as administrator.
$ErrorActionPreference = 'Stop'
$bios = Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS'
$root = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'
$state = Get-ItemProperty "$root\Servicing" -ErrorAction SilentlyContinue
$enabled = Confirm-SecureBootUEFI
$kek = (Get-SecureBootUEFI -Name KEK).Bytes
$db = (Get-SecureBootUEFI -Name db).Bytes
$k = [Text.Encoding]::ASCII.GetString($kek)
$d = [Text.Encoding]::ASCII.GetString($db)
# Subject-name checks are indicators only. They do not authenticate certificates.
[pscustomobject]@{
    Model = $bios.SystemProductName
    BIOS = $bios.BIOSVersion
    SecureBoot = $enabled
    KEKBytes = $kek.Length
    KEK2011 = $k.Contains('Microsoft Corporation KEK CA 2011')
    KEK2023 = $k.Contains('Microsoft Corporation KEK 2K CA 2023')
    WindowsCA2023 = $d.Contains('Windows UEFI CA 2023')
    MicrosoftCA2023 = $d.Contains('Microsoft UEFI CA 2023')
    OptionROM2023 = $d.Contains('Microsoft Option ROM UEFI CA 2023')
    Status = $state.UEFICA2023Status
    ErrorEvent = $state.UEFICA2023ErrorEvent
    LastKEKError = $state.KEKLastUpdateErrorReason
} | Format-List
tpmtool.exe getdeviceinformation
if ($LASTEXITCODE) { throw 'TPM query failed. Check device readiness.' }
