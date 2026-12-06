<p align="center">
  <img width="640" alt="Vico Safe Optimizer" src="https://github.com/user-attachments/assets/83a53a05-755c-481e-823e-61cf38038eec">
</p>

# VSO7 · Vico Safe Optimizer

**Tune, diagnose, and clean up Windows 11.** Review recommendations for your PC, choose the changes you want to apply, and use Recovery to roll back supported changes.

[![Latest release](https://img.shields.io/github/v/release/saturnus25/VSO?style=for-the-badge&logo=github&label=Latest%20release&color=287a99)](https://github.com/saturnus25/VSO/releases/latest) [![Windows 11 x64](https://img.shields.io/badge/Windows%2011-x64-0078d4?style=for-the-badge)](#requirements) [![MIT license](https://img.shields.io/badge/License-MIT-38845a?style=for-the-badge)](LICENSE)

[Download](https://github.com/saturnus25/VSO/releases/latest) · [Quick start](#quick-start) · [Windows build compatibility](#windows-build-compatibility) · [Recovery](#recovery) · [Manual en español](https://github.com/saturnus25/VSO/blob/main/VSO7_MANUAL_TECNICO_ES.md)

## Quick start

### Requirements

- Windows 11 x64
- Windows PowerShell 5.1 (Desktop edition)
- Administrator permissions to apply system changes

### Run the ZIP

1. Download the VSO7 ZIP from the [latest release](https://github.com/saturnus25/VSO/releases/latest).
2. Extract the complete `VSO7` folder to a local drive.
3. Run **`START VSO7.bat`** from the extracted folder. The launcher checks the package and starts the PowerShell host. If Windows blocks the downloaded scripts, run **`UNBLOCK VSO7.bat`** once and retry.

The normal launcher opens Windows Terminal when available and falls back to Windows Console Host. To open Console Host directly, use **`START-VSO7-Compatibility-Mode.bat`**. Keep the support window open during the handoff so startup can finish.

### Download the ZIP with PowerShell

Paste this single line into PowerShell from the folder where you want to extract VSO7. It downloads the ZIP to the temporary folder, extracts it into `.\VSO7`, and removes the temporary ZIP.

```powershell
$zip = "$env:TEMP\VSO7-1.2.7.zip"; Invoke-WebRequest -Uri 'https://github.com/saturnus25/VSO/releases/download/v1.2.7/VSO7-1.2.7.zip' -OutFile $zip -UseBasicParsing -ErrorAction Stop; Expand-Archive -LiteralPath $zip -DestinationPath '.\VSO7' -Force -ErrorAction Stop; Remove-Item -LiteralPath $zip
```

Open the extracted `VSO7` folder inside that directory and run `START VSO7.bat`.

### Install with PowerShell

VSO7 1.2.7 requires version **1.0.3 or later** of the [VSO PowerShell module](https://github.com/saturnus25/VSO-PowerShell-Module). Install and start VSO7 with PSResourceGet.

```powershell
Install-PSResource VSO
Install-VSO
Start-VSO
```

On Windows PowerShell 5.1 with PowerShellGet, use `Install-Module VSO` in place of `Install-PSResource VSO`.

- Run `Update-VSO` to update the application. If you also need a newer module, run `Update-PSResource VSO` or `Update-Module VSO` first.
- Run `Get-VSOStatus` or `Get-VSOInstallation` to check your setup. `Help-VSO` lists available commands.
- Run `Install-VSO -Path 'D:\VSO'` to choose an installation folder. The module supports per-user and all-user installations.
- `Stop-VSO` requires `-Force` to terminate an instance. Use `Reset-VSO -WhatIf` to preview application file removal. Use VSO7 Recovery to restore supported Windows settings.

### Verify the ZIP

Compare the SHA-256 of your download with the matching `.zip.sha256` file on the [release page](https://github.com/saturnus25/VSO/releases/latest). For example, run this from your download folder for VSO7 1.2.7.

```powershell
Get-FileHash -LiteralPath '.\VSO7-1.2.7.zip' -Algorithm SHA256
```

The extracted folder also contains `SHA256SUMS.txt` for the individual files.

## What you can do

- **Review recommendations.** Generate an editable plan for your PC or a supported tweak category, then choose which changes to apply.
- **Tune Windows.** Explore gaming, graphics, network, privacy, startup, and background-process settings grouped by purpose and risk.
- **Manage apps and storage.** Review installed apps, select packages to remove, and use the cleanup tools.
- **Diagnose and recover.** Inspect hardware and Windows information, check for pending restarts, and restore supported changes from Recovery.

<img width="960" alt="VSO7 1.1.1 console main menu" src="https://github.com/user-attachments/assets/2c4aa5b7-23c0-44a3-9470-7bd7a27532ae">

*Console preview from VSO7 1.1.1.*

The console remembers your language choice (**English** or **Spanish**). Open **Language / appearance → Animated background** to select a theme such as **Fire** or **Flame Fire**, choose **Random**, or disable animation. At a menu prompt, press **Ctrl+F** to pause or resume animation. The graphical interface is still in development.

## Windows build compatibility

In Extreme mode, VSO7 asks for approval before applying **High** or **Very Dangerous** tweaks if Windows is newer than the last validated build (**26200**) or VSO7 cannot identify the build. Declining cancels that attempt.

- **From the VSO7 menu**, accept the warning when you apply your selection. VSO7 remembers the approval for that build until you close the app.
- **From the command line**, run the following from the extracted `VSO7` folder to skip the build confirmation with `--force`.

```powershell
powershell.exe -NoProfile -File .\VSO7.ps1 -DirectAction Extreme --force
```

If you call the script directly from a PowerShell session, use `.\VSO7.ps1 -DirectAction Extreme -Force`.

VSO7 still checks required components, pending restarts, and Recovery prerequisites. Risk confirmations still apply. The log records each tweak that reaches execution on an unvalidated build.

## Recovery

> [!IMPORTANT]
> Review the selection and its risk levels before applying changes. Recovery records supported changes and requires a restore point where applicable. Some operations, including app removal and explicitly marked special changes, may require manual recovery.

- **Shared targets.** Recovery preserves the original backup and links later changes to it. Restore the newer operation first if Recovery reports a dependency. Use VSO7 1.2.6 or later to restore sessions containing this history.
- **Scheduled tasks.** Use VSO7 1.2.7 or later to restore sessions created by the 1.2.7 native engine.
- **Pending restart.** VSO7 reports the Windows signal it detected. An empty file-rename queue alone does not count as a pending restart.
- **Existing Recovery records.** If native Recovery already owns a Game Mode change, VSO7 preserves the original rollback record. Conflicting or ambiguous ownership blocks the change.
- **Automatic app removal.** The editable plan can suggest detected Appx packages marked safe and selected by default. WinGet entries and special removals stay in manual mode. For a combined plan, selected tweaks finish successfully before app removal begins.

## Documentation and support

- [Technical user guide in English](https://github.com/saturnus25/VSO/blob/main/VSO7_TECHNICAL_USER_GUIDE_EN.md) and [manual técnico en español](https://github.com/saturnus25/VSO/blob/main/VSO7_MANUAL_TECNICO_ES.md) cover setup, tweak categories, automation, and Recovery.
- Find downloads, release notes, and checksums under [GitHub Releases](https://github.com/saturnus25/VSO/releases).
- For a bug report, include the VSO7 version, Windows build, steps to reproduce, and any relevant error or log. [GitHub Issues](https://github.com/saturnus25/VSO/issues)
- Share feature ideas in [GitHub Discussions](https://github.com/saturnus25/VSO/discussions/categories/ideas).

## Source and license

The launcher runs [`VSO7.ps1`](VSO7.ps1). The startup check compares it with the versioned copy, [`VSO7_7.0.0_RC_R80.ps1`](VSO7_7.0.0_RC_R80.ps1). Both ship in the ZIP.

VSO7 uses the [MIT License](LICENSE). See the [third-party notices](THIRD_PARTY_NOTICES.md) and the [Win11Debloat license](LICENSE.Win11Debloat.txt). The separate VSO PowerShell module has its own license and versioning.

AI tools have assisted with code, debugging, tests, and documentation. The project owner handles integration and maintenance.
