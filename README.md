# Alienware Aurora R10 AMD | TPM Community Fix for Anti-Cheat & Secure Boot

You finally have time for a few matches, but the anti-cheat stops you before you even reach the lobby. You check Windows and both TPM 2.0 and Secure Boot are already on. So what’s missing?

On my **Alienware Aurora R10 Ryzen Edition**, Windows said the TPM was ready, but the firmware still had a known issue with attestation. That’s the check some games use to verify your PC’s security settings. I also ran into a separate Secure Boot certificate warning, so I’ve documented both fixes here.

**Start with the exact error your game shows.** Use the table below to find the right [checks](#preflight) before touching the BIOS. If you’re here for a TPM error, you can skip the certificate steps unless Windows also shows that specific warning.

| Symptom | Check first | Action |
| --- | --- | --- |
| Anti-cheat reports outdated TPM firmware even with TPM 2.0 enabled | AMD firmware version matches `3.*.0.*` | [A. TPM attestation](#a-tpm-attestation) |
| Windows Security warns about automatic certificate updates | Secure Boot on, event 1803, 2023 KEK missing | [B. Secure Boot certificates](#b-secure-boot-certificates) |
| Secure Boot off, missing PK, Audit Mode or an IOMMU error | Different failure mode | Stop here. These steps do not address it. |

> [!WARNING]
> Firmware changes require experience. A failed flash can leave the board unbootable. Clearing fTPM can permanently remove access to encrypted data, credentials and keys. Read the recovery checklist before changing anything. This independent guide covers one hardware configuration. Do not extrapolate to the R14, Intel models or other R10 board revisions.

## Tested results

| Check | Before | After |
| --- | --- | --- |
| BIOS | 2.10.0 | 98.10.0 I-REV |
| AMD fTPM | 3.92.0.5 | 3.92.2.5 |
| Secure Boot | Enabled | Enabled |
| Microsoft KEK 2011 / 2023 | Present / absent | Both present |
| KEK database | 1,560 bytes | 3,066 bytes |
| Windows certificate servicing | InProgress, 1803 | Updated, active error cleared |

These are local measurements. Database size varies by machine. Windows reported TPM readiness even before the fix. No game-specific attestation pass or final Windows Security screenshot was recorded.

## Preflight

> [!TIP]
> **New to BIOS settings?** I recommend using an AI assistant to help you interpret the checks and compare your screen with the photos below. Try asking, "Which section applies to my results, and what should I verify before changing anything?" Hide service tags and never share recovery keys. Check the answer against the linked vendor documentation. If the prompts differ or you are unsure how to recover your data, stop and get hands-on help before proceeding.

Use **Windows PowerShell as Administrator**. Read the scripts before running them from the repository folder. If local policy blocks a script, inspect its contents and use the read-only commands directly.

```powershell
.\Check-R10.ps1
manage-bde -status
```

[Check-R10.ps1](Check-R10.ps1) reads firmware variables, scans for certificate subject names and runs `tpmtool`. A blank registry field means the value was unavailable. A failed read does not prove a key is absent.

- Confirm the exact model and board compatibility. Have a tested backup of important files, stable power and a recovery plan for this board.
- Check **every volume**. The test machine was fully decrypted. For encrypted systems, verify the corresponding recovery keys offline, including the key IDs. Follow [Microsoft's BitLocker guidance](https://learn.microsoft.com/en-us/troubleshoot/windows-client/windows-security/suspend-bitlocker-protection-non-microsoft-updates) and suspend protection as appropriate before firmware changes. Resume and verify it after the last reboot. On managed devices, contact IT.
- Verify you can sign in without your Windows Hello PIN. Account for other TPM-backed credentials, passkeys and encryption. Stop if you cannot recover them. [Microsoft TPM clearing precautions](https://learn.microsoft.com/en-us/windows/security/hardware-security/tpm/initialize-and-configure-ownership-of-the-tpm)
- Export current UEFI databases to a separate drive before making changes. Replace D with your USB letter and use a new directory each time.

```powershell
.\Backup-SecureBoot.ps1 -Destination 'D:\SecureBoot_Backup'
```

Check for four nonempty files with hashes. Keep a second copy off the PC. These exports contain public PK, KEK, db and dbx data. They cannot recover BitLocker keys, restore TPM secrets or guarantee firmware recovery.

## A. TPM attestation

[AMD PA-420](https://www.amd.com/en/resources/support-articles/faqs/pa-420.html) identifies the affected version pattern. If your AMD fTPM is already on `3.*.2.*` or later confirmed compatible firmware, skip this flash. Check your [game's requirements](https://support.activision.com/en/articles/trusted-platform-module-and-secure-boot) separately.

### BIOS 98.10.0

- [Dell R10 I-REV FAQ and support route](https://www.dell.com/community/en/conversations/alienware-desktops/alienware-aurora-r10-ryzen-edition-tpm-attestation-failure-faq/6afcd8ade7179c3ceb0dbd94) &middot; KB 000387773. Ask Dell to confirm applicability and the file digest.
- [Salesforce file page for the 98.10.0 ZIP](https://dellservices.my.salesforce.com/sfc/p/0b000000GaMp/a/Do0000002i1R/fLY4pSHSyw4uXZbLhl95a.FPU89H0QU6_qyGt6omMNE) &middot; External link, availability may change.

> [!IMPORTANT]
> **The tested EXE reported `NotSigned` in Windows Authenticode.** Its PE certificate directory was empty. This check says nothing about internal firmware signatures. [SHA256SUMS](SHA256SUMS) identifies the local test files only. Matching a hash here cannot establish Dell authorship. Stop if you cannot independently verify origin and compatibility. Never bypass signature or platform checks.

Compare both files from their respective directories before considering a flash. No firmware is hosted here.

```powershell
Get-FileHash .\Alienware_Aurora_Ryzen_Edition_98.10.0.zip -Algorithm SHA256
Get-FileHash .\Alienware_Aurora_Ryzen_Edition_98.10.0.exe -Algorithm SHA256
Get-AuthenticodeSignature .\Alienware_Aurora_Ryzen_Edition_98.10.0.exe
```

### What happened on the test machine

![Security tab with Firmware TPM enabled](docs/images/firmware-tpm.webp)

Check Firmware TPM under Security. If it is already enabled, leave it alone.

1. The verified model started on 2.10.0. The Windows updater went directly to 98.10.0 without a downgrade. Follow the instructions supplied with your approved package. Close apps and do not interrupt power or automatic restarts.
2. On the AMD prompt about changed fTPM NV structure, **N** preserved the old record and Windows booted with TPM unavailable. If uncertain, preserve the record and review your recovery options. Do not clear the TPM as routine troubleshooting.

   ![AMD fTPM warning with Y to reset and N to preserve the previous record](docs/images/ftpm-reset.webp)

   Read the warning before pressing a key. The reset can destroy access to encrypted data.

3. After confirming the OS drive was fully decrypted and credentials were recoverable, **Y** at the next identical prompt reset fTPM. This destroys the old TPM keys. Never assume another machine has the same encryption state.
4. Back in Windows, run `.\Check-R10.ps1`. Verify BIOS, TPM version, initialization, attestation readiness and Secure Boot. Test the actual anti-cheat. If the TPM is already working, do not reset it again.

## B. Secure Boot certificates

Only follow this section if you match **all** of these checks after normal Windows updates and a reboot.

- Secure Boot is active in Deployed Mode. The 2011 KEK is present.
- The Windows, Microsoft UEFI and Option ROM 2023 certificates are already in db.
- The Microsoft 2023 KEK is missing. Windows reports event 1803 with `Firmware_MissingKEKInPackage`.

If the KEK is already present, skip directly to **Refresh and verify**. If the machine does not match, see [Microsoft troubleshooting](https://support.microsoft.com/en-us/servicing/os/secure-boot/2026/03/secure-boot-troubleshooting-guide). [Dell's platform notice](https://www.dell.com/support/kbdoc/en-us/000378734/microsoft-2011-secure-boot-certificates-expiration-for-out-of-scope-platforms-for-bios-updates) explains why resetting factory keys can remove newer certificates.

### Prepare a FAT32 USB drive

Repeat the backup with a fresh folder if the BIOS changed. Download [Microsoft Corporation KEK 2K CA 2023](https://go.microsoft.com/fwlink/?linkid=2239775) from Microsoft. Compare with the [Microsoft manifest](https://github.com/microsoft/secureboot_objects/blob/main/Templates/MostCompatible.toml). The tested file was a 1,462-byte X.509 DER certificate with a .crt extension. Copy it to the USB root and verify the **USB copy**.

```powershell
$file = 'D:\microsoft corporation kek 2k ca 2023.crt'
$cert = [Security.Cryptography.X509Certificates.X509Certificate2]::new($file)
$cert.Subject
$cert.Issuer
if ($cert.Thumbprint -ne '459AB6FB5E284D272D5E3E6ABC8ED663829D632B' -or
    (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne '3CD3F0309EDAE228767A976DD40D9F4AFFC4FBD5218F2E8CC3C9DD97E8AC6F9D') {
    throw 'Stop. Unexpected certificate or file contents.'
}
```

### Append once on the R10

This is a manual workaround observed on BIOS 98.10.0. It changes the firmware trust store. **Never use Replace, Delete, Reset all Keys or factory defaults.** Leave PK, db and dbx alone.

1. With the USB connected, restart and press F2. Open **Security > Expert Key Management**. Leave Secure Boot enabled and in Deployed Mode.

   ![Secure Boot enabled in Deployed Mode with Custom Mode initially disabled](docs/images/secure-boot-mode.webp)

   Starting state on the test R10, before enabling Custom Mode.

2. Enable **Custom Mode**. Select **KEK > Append from File**. If the options differ, stop.

   ![KEK menu showing Save, Replace, Append and Delete](docs/images/kek-append.webp)

   Choose **Append from File**. The first entry is highlighted in this photo.

3. At the specific prompt asking whether to load the **factory default KEK**, select **No** to browse external media. Yes selects the factory key.

   ![Append from File dialog with Yes for factory defaults and No for external media](docs/images/kek-external-media.webp)

   Choose **No** here for the USB drive. The highlighted **Yes** loads the factory key.

4. Choose the FAT32 USB partition, avoiding the internal NVMe and any UEFI_NTFS helper partition. Select the verified certificate. If asked, use **Public Key Certificate / X.509 DER**.
5. Confirm only the intended KEK append. After success, save and exit. Avoid toggling Custom Mode back as a cleanup step. Some Dell firmware restores defaults when leaving it. Never repeat the import just because Windows still shows a warning.

### Refresh and verify

Run `.\Check-R10.ps1` again. Confirm Secure Boot is still on, both KEKs appear and all three db checks remain true. If any expected keys disappeared, stop. Do not clear the TPM or reset the databases.

On the test machine the warning persisted until Windows processed the change. The following **starts Windows servicing** and may apply pending Secure Boot updates. It is separate from the read-only check.

```powershell
Start-ScheduledTask -TaskPath '\Microsoft\Windows\PI\' -TaskName 'Secure-Boot-Update'
```

Allow the task to finish, reboot if requested and rerun the check. Look for **Updated** and no active 1803 error. A historical KEK error remained on the test PC. `AvailableUpdates = 0x4000` was present both before and after, so that value alone did not establish success. If still pending, check the latest TPM-WMI events and the Microsoft guide above. Do not edit the registry to hide a warning.

## Reporting results

Include the CPU, motherboard revision, old and new BIOS and TPM versions, servicing status and exact game error. Redact service tags, personal details, recovery material and support identifiers. Never upload firmware, key exports or recovery keys to an issue.
