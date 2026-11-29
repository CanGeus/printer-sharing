# 🖨️ Windows Printer Share Toolkit (Win 7 / 10 / 11)

<p align="center">
  <a href="README.md"><b>Bahasa Indonesia</b></a> •
  <a href="README.en.md"><b>English</b></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/OS-Windows%207%20%7C%2010%20%7C%2011-blue?logo=windows" alt="Supported OS" />
  <img src="https://img.shields.io/badge/PowerShell-2.0%20%7C%205.1+-blue?logo=powershell" alt="PowerShell Version" />
  <img src="https://img.shields.io/badge/Protocol-SMB2%20(No%20SMB1)-brightgreen" alt="Protocol SMB2" />
  <img src="https://img.shields.io/badge/Architecture-x86%20%7C%20x64-orange" alt="Architecture" />
  <img src="https://img.shields.io/badge/version-1.0.0-blue" alt="Version" />
  <img src="https://img.shields.io/badge/license-MIT-green" alt="License MIT" />
</p>

A PowerShell and Batch automation toolkit designed to share a locally attached **USB printer** from a Host PC to other Client PCs across a local network reliably and securely using **SMB2 (no SMB1 required)**.

Specifically built to eliminate recurring Windows printer sharing errors caused by post-*PrintNightmare* security hardening, RPC authentication restrictions, and Windows 11 24H2 security policies, including:
- `0x0000011b` (*RPC authentication level privacy*)
- `0x00000bc4` (*Printer driver was not found / Point and Print policy*)
- `0x00000709` (*Cannot set default printer*)
- `0x0000007e` (*Architecture mismatch: 32-bit x86 vs 64-bit x64*)
- `0x00000005` (*Access Denied / Guest connection restrictions*)
- Network printers randomly disappearing or going offline after cumulative Windows updates.

---

## 📑 Table of Contents

- [Key Features](#-key-features)
- [Compatibility Matrix (Host × Client)](#-compatibility-matrix-host--client)
- [Directory Structure](#-directory-structure)
- [Prerequisites](#-prerequisites)
- [Quick Start (Interactive Menu)](#-quick-start-interactive-menu)
- [CLI Mode & Connection Profile](#-cli-mode--connection-profile)
- [Quick Start Guide](#-quick-start-guide)
  - [Step 1: Setup on the Host PC](#step-1--setup-on-the-host-pc)
  - [Step 2: Connect from Client PCs](#step-2--connect-from-client-pcs)
- [Diagnostics & Verification](#-diagnostics--verification)
- [Troubleshooting Tree](#-troubleshooting-tree)
- [Rollback (Restore Defaults)](#-rollback-restore-defaults)
- [Common Troubleshooting & Error Codes](#-common-troubleshooting--error-codes)
- [Security Principles](#-security-principles)
- [Development & Testing](#-development--testing)

---

## 🚀 Key Features

- **Secure & Modern**: Operates purely over **SMB2/SMB3**. Insecure, legacy **SMB1 remains completely disabled**.
- **Cross-Windows Compatibility**: Smoothly bridges Windows 7 (32-bit & 64-bit), Windows 10, and Windows 11 (including build 24H2).
- **Automated Host Configuration**: Automatically adjusts Network Profile to *Private*, configures firewall rules, starts discovery services (*Spooler*, *LanmanServer*, *FDResPub*, *upnphost*), and configures share permissions.
- **Cross-Architecture Support**: Built-in `-Mode LocalPort` workflow allows 32-bit (x86) Windows 7 clients to print to 64-bit (x64) hosts without driver architecture conflicts.
- **Dry-Run Mode (`-WhatIf`)**: Safely test and preview all changes before applying them.
- **Automated Rollback Journal**: Saves state snapshots in JSON / text logs, allowing you to restore the system to its prior state with a single command.
- **Pre-check**: before running an operation, the menu verifies Administrator rights, Windows version, the *Print Spooler* service, printer availability, host connectivity (port 445), and backup availability. Serious problems cancel the operation automatically.
- **Automatic Final Verification**: after an operation, the menu confirms the real result — the printer is actually shared, installed on the client, or the repair registry value is applied.
- **No Password on the Command Line**: host credentials are requested silently and are never passed as command-line arguments (so they never appear in the process list).
- **Diagnostic Report**: export diagnostic results to a text file to share with IT support.
- **STATUS Dashboard & Test Print**: a one-screen snapshot of the PC plus a test-page button directly in the menu.
- **Connect from Host List**: after listing printers on a host, just pick a number to connect (no need to type the share name).
- **Dry-run for Every Operation**: before sharing, unsharing, repairing, or rolling back, you can choose a simulation to see what would happen without changing the system.
- **Rollback Verification**: after a rollback, the menu compares registry values with the backup file and reports `[OK]`/`[WARN]`.
- **Share-Name Conflict Check**: the menu warns when the chosen share name is already used by another printer.
- **Change Summary**: before applying the compatibility fix, the menu shows a summary of changes and confirms that old values are saved to a backup.
- **DOCTOR / CLI Mode**: a fast read-only health check (`-Doctor`), a status snapshot (`-Action status`), report export (`-Action report`), and help (`-Action help`) — all non-interactive and suitable for scheduled tasks.
- **Unattended Config**: CLI defaults live in `config.txt` (`Language`, `DoctorReport`, `DoctorStrict`). No passwords in the config.
- **Last Connection Profile**: host, share name, and username are remembered after a successful connection and offered again on the next connect (never the password).

---

## 🧭 Compatibility Matrix (Host × Client)

Always run the script that matches the **Client's OS** (not the Host's OS):

| Host (USB Printer Attached) ↓ / Client → | Win 7 (64-bit) Client | Win 7 (32-bit) Client | Win 10 Client | Win 11 Client |
|---|---|---|---|---|
| **Windows 7 Host** | `client\Win7\02-Connect-Win7.cmd`<br>or `.ps1` | `client\Win7\02-Connect-Win7.ps1`<br>`-Mode LocalPort` | `client\Win10\02-Connect-Win10.ps1` | `client\Win11\02-Connect-Win11.ps1` |
| **Windows 10 Host** | `client\Win7\02-Connect-Win7.cmd`<br>or `.ps1` | `client\Win7\02-Connect-Win7.ps1`<br>`-Mode LocalPort` | `client\Win10\02-Connect-Win10.ps1` | `client\Win11\02-Connect-Win11.ps1` |
| **Windows 11 Host** *(incl. 24H2)* | `client\Win7\02-Connect-Win7.cmd`<br>or `.ps1` | `client\Win7\02-Connect-Win7.ps1`<br>`-Mode LocalPort` | `client\Win10\02-Connect-Win10.ps1` | `client\Win11\02-Connect-Win11.ps1` |

> [!NOTE]
> - **Windows 7 32-bit (x86) Clients**: Must use `-Mode LocalPort` combined with official 32-bit vendor INF driver files.
> - **Windows 11 (Build 24H2+) Hosts**: Microsoft blocks unauthenticated guest access by default. Ensure the Host has a password-protected local account and connect from the client using `-SaveCredential`.
> - **Driver Type 4**: Windows 11 frequently installs generic *Type 4 (IPP/Class)* drivers that cannot be shared with Windows 7. Install the manufacturer's official *Type 3* driver on the Host.

---

## 📂 Directory Structure

```text
printer-share-toolkit/
├── Menu.cmd                      # Interactive menu launcher (double-click, auto-Administrator)
├── Menu.ps1                      # Menu logic (PowerShell 2.0+ compatible)
├── host/                         # Scripts to execute on the PC physically connected to the printer
│   ├── Win7/
│   │   ├── 01-Sharing-Win7.ps1   # PowerShell 2.0 compatible
│   │   └── BACA-INI.md
│   ├── Win10/
│   │   ├── 01-Sharing-Win10.ps1
│   │   └── BACA-INI.md
│   └── Win11/
│       ├── 01-Sharing-Win11.ps1  # Includes Windows 11 & WPP verification
│       └── BACA-INI.md
├── client/                       # Scripts to execute on PCs that need to print
│   ├── Win7/
│   │   ├── 02-Connect-Win7.cmd   # Instant batch script for Win7 x64 (no PS required)
│   │   ├── 02-Connect-Win7.ps1   # PowerShell script (supports x86 LocalPort mode)
│   │   └── BACA-INI.md
│   ├── Win10/
│   │   ├── 02-Connect-Win10.ps1
│   │   └── BACA-INI.md
│   └── Win11/
│       ├── 02-Connect-Win11.ps1
│       └── BACA-INI.md
├── tools/                        # Diagnostic and recovery utilities
│   ├── 03-Test-PrinterShare.ps1  # Non-destructive diagnostic auditor (Read-only)
│   ├── 04-Fix-LegacyCompat.ps1   # Standalone legacy Win7 compatibility patcher
│   ├── 05-Rollback.ps1           # Rollback changes on Windows 10/11 Hosts
│   ├── 05-Rollback-Win7.ps1      # Rollback changes on Windows 7 Hosts
│   └── dev/
│       └── Test-Scripts.ps1      # Syntax, PS 2.0 compatibility, and lint checks
├── tests/                        # Pester tests (menu, structure, quality checker)
│   ├── Run-Tests.ps1             # Runs the whole test suite
│   └── *.Tests.ps1
├── .github/workflows/ci.yml      # CI: automated lint + tests on push / pull request
├── .editorconfig                 # Writing style (encoding, indentation, line endings)
├── CHANGELOG.md                  # Change history
├── VERSION                       # Application version
├── LICENSE                       # MIT License
├── README.md                     # Indonesian Documentation
└── README.en.md                  # English Documentation
```

---

## ⚙️ Prerequisites

1. **Run as Administrator**:
   Right-click PowerShell or Command Prompt and choose **Run as Administrator**.
2. **Set Execution Policy (Current Process Only)**:
   If PowerShell blocks script execution, run:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   ```
3. **Special Windows 11 Note (Protected Print Mode)**:
   If your Host runs Windows 11, ensure *Windows Protected Print Mode* is turned off:
   Go to `Settings` → `Bluetooth & devices` → `Printers & scanners` → turn off **Windows protected print mode**.

---

## 🚀 Quick Start (Interactive Menu)

Don't want to type long PowerShell commands? Use the **interactive menu** instead:

1. Open this project folder.
2. Double-click **`Menu.cmd`** (or type `Menu.cmd` in Command Prompt).
3. Choose **Yes** on the *User Account Control* (UAC) prompt — the menu requests Administrator rights automatically.
4. Pick a menu number, then answer the short prompts.

```text
============================================================
                 PRINTER SHARING TOOLKIT  v1.0.0
============================================================
  This OS : Windows 10 64-bit
  Shared printers : none yet

   1. HOST      - Share a printer from this PC
   2. CLIENT    - Connect to a shared printer
   3. DIAGNOSE  - Check sharing problems (read-only)
   4. REPAIR    - Fix Windows 7 compatibility
   5. ROLLBACK  - Restore host settings
   6. LOGS      - View recent logs & backups
   7. HELP      - Quick guide & open README
   8. LANGUAGE  - Switch language (ID/EN)
   9. STATUS    - Snapshot of this PC
  10. TEST PRINT - Send a test page to a printer
   0. EXIT
```

The menu detects your Windows version (7 / 10 / 11) and picks the right script, so you never have to remember parameters like `-PrinterName`, `-Server`, `-ShareName`, or `-AllowLegacyWin7`.

> [!TIP]
> - **HOST**: choose `1` → `2` to share a printer. Just pick the printer from the list and answer prompts such as *"Are there Windows 7 clients?"*. Use `1` → `4` to stop sharing (unshare).
> - **CLIENT**: choose `2` → `2` to connect. For Windows 7 32-bit, use the *LocalPort* option and provide the `.inf` driver path.
> - **DIAGNOSTICS**: choose `3` (safe, changes nothing). Afterwards, answer **y** to save a full text report in the log folder (e.g. `diagnosa-20261126-130034.txt`) — handy for sending to IT support.
> - **CLIENT from list**: choose `2` → `1` to list printers shared by a host; you can then answer **y** and pick a number to connect directly without typing the share name.
> - **STATUS**: choose `9` for a snapshot of this PC (host/client role, Administrator, Spooler, printer count, host connections, network profile, latest backup, version).
> - **TEST PRINT**: choose `10` to send a test page to a selected printer.
> - **LOGS**: choose `6` to list recent logs/backups, open the folder, or view the content.
> - **LANGUAGE**: choose `8` to switch between Indonesian and English; the choice is remembered.
> - **Pre-check**: every operation starts with a short check (Administrator, Spooler, printer, host connectivity, backup). Serious problems cancel the operation automatically.
> - **Final verification**: after an operation the menu shows the result (`[OK]`/`[WARN]`) so you know it truly succeeded. After a ROLLBACK, registry values are also compared with the backup file.
> - **Dry-run**: most operations offer a dry-run — answer `y` to see the plan without changing anything.
> - **Share-name conflict**: if the share name is already used by another printer, the menu warns and offers to cancel.
> - **Last profile**: after a successful connection the host/share/username are saved. On the next connect, answer **y** to reuse them, or choose menu `2` → `6` to view/clear the profile. Passwords are never saved.
> - The menu only **wraps** the original scripts in `host\`, `client\`, and `tools\`; manual PowerShell usage below still works exactly as before.

---

## 🤖 CLI Mode & Connection Profile

To run checks without pressing keys (for example from *Task Scheduler* or a monitoring script), call `Menu.ps1` directly:

```powershell
# Fast read-only health check (recommended)
powershell -ExecutionPolicy Bypass -File .\Menu.ps1 -Doctor

# Check a specific host; SMB port 445 is checked too
powershell -ExecutionPolicy Bypass -File .\Menu.ps1 -Doctor -Server HOST-PC

# Snapshot / export a report / show help
powershell -ExecutionPolicy Bypass -File .\Menu.ps1 -Action status
powershell -ExecutionPolicy Bypass -File .\Menu.ps1 -Action report -Server HOST-PC -Share NAME
powershell -ExecutionPolicy Bypass -File .\Menu.ps1 -Action help
```

| Option | Purpose |
| --- | --- |
| `-Doctor` | Pre-check + STATUS + diagnostics; changes nothing |
| `-Action status` | Only a snapshot of this PC |
| `-Action report` | Save a diagnostic report into the log folder |
| `-Action help` | Show the option list |
| `-Server HOST` | Host name/IP to check |
| `-Share NAME` | Share name for the report |
| `-Language id\|en` | Language for this session only |
| `-ConfigPath PATH` | Use an alternate config file |

**Unattended config** — create `%ProgramData%\PrinterShare\config.txt`:

```text
# Options for CLI / Doctor mode
Language=id
DoctorReport=1
DoctorStrict=1
```

- `DoctorReport=1` saves a report automatically after `-Doctor`.
- `DoctorStrict=1` makes `-Doctor` exit with **code 1** when a check is `FAIL` (useful for CI/monitoring alerts). Without it, the exit code is always `0`.
- **Never put a password in this file.**
- The config does not change the interactive menu; the menu language is still stored in `lang.txt`.

**Last connection profile** is stored in `%ProgramData%\PrinterShare\last-connection.txt` with `Server`, `ShareName`, `User`, and `SavedAt`. It is written only after a verified connection, offered again on the next client connect, and can be cleared via menu `2` → `6`. Passwords are never written to this file.

---

## 📖 Quick Start Guide

### Step 1 — Setup on the Host PC

Perform these steps on the PC connected to the printer via USB.

1. Open PowerShell as **Administrator**.
2. Navigate to the appropriate folder according to the Host's OS:
   ```powershell
   # If Host is Windows 10:
   cd host\Win10

   # If Host is Windows 11:
   cd host\Win11

   # If Host is Windows 7:
   cd host\Win7
   ```
3. List installed printers to verify the exact printer name:
   ```powershell
   .\01-Sharing-Win10.ps1 -ListPrinters
   ```
4. *(Optional)* Perform a dry-run to preview actions:
   ```powershell
   .\01-Sharing-Win10.ps1 -PrinterName "EPSON L120 Series" -AllowLegacyWin7 -WhatIf
   ```
5. Apply the sharing configuration:
   ```powershell
   # If you have Windows 7 client computers on the network:
   .\01-Sharing-Win10.ps1 -PrinterName "EPSON L120 Series" -AllowLegacyWin7

   # If ALL clients are Windows 10 / 11 (maximum security):
   .\01-Sharing-Win10.ps1 -PrinterName "EPSON L120 Series"
   ```

Upon completion, the script outputs the network path (**UNC Path**), e.g.:
```text
\\HOST-PC-NAME\EPSON-L120
```
> [!IMPORTANT]
> Note down the computer name (`HOST-PC-NAME`) and share name (`EPSON-L120`) for client configuration.

---

### Step 2 — Connect from Client PCs

Perform these steps on the computer from which you want to print.

#### Scenario A: Windows 10 or Windows 11 Client

Open PowerShell (Administrator recommended for seamless driver installation):

```powershell
# For Windows 10 Client:
cd client\Win10
.\02-Connect-Win10.ps1 -Server HOST-PC-NAME -ShareName EPSON-L120 -SetDefault -TestPage

# For Windows 11 Client:
cd client\Win11
.\02-Connect-Win11.ps1 -Server HOST-PC-NAME -ShareName EPSON-L120 -SetDefault -TestPage
```

> **Credential Tip**: If the Host requires authentication (e.g., Windows 11 24H2), append `-SaveCredential` to store login credentials permanently in Windows Credential Manager:
> ```powershell
> .\02-Connect-Win10.ps1 -Server HOST-PC-NAME -ShareName EPSON-L120 -SaveCredential
> ```

---

#### Scenario B: Windows 7 (64-bit) Client

You can use the simple batch file (no PowerShell required) or the PowerShell script:

- **Option 1: Batch Script (Fastest & Simplest)**:
  ```cmd
  cd client\Win7
  02-Connect-Win7.cmd HOST-PC-NAME EPSON-L120
  ```
- **Option 2: PowerShell Script**:
  ```powershell
  cd client\Win7
  .\02-Connect-Win7.ps1 -Server HOST-PC-NAME -ShareName EPSON-L120 -SetDefault -TestPage
  ```

> [!NOTE]
> **No password on the command line.** The batch script never accepts a password as an argument (so it never appears in the process list). If the Host requires a login, pass the user name as the third argument — the password is then requested directly and silently by `net use`:
> ```cmd
> 02-Connect-Win7.cmd HOST-PC-NAME EPSON-L120 username
> ```

---

#### Scenario C: Windows 7 (32-bit / x86) Client

Modern 64-bit hosts cannot serve 32-bit print drivers automatically. The recommended solution is **LocalPort** mode paired with official 32-bit vendor drivers:

1. Download the **32-bit (x86)** driver from the manufacturer's website (Epson, Canon, HP, Brother, etc.).
2. Extract the driver archive to a local path, such as `C:\Driver\x86\`.
3. Open an elevated PowerShell terminal on the Windows 7 client:
   ```powershell
   cd client\Win7
   .\02-Connect-Win7.ps1 -Server HOST-PC-NAME -ShareName EPSON-L120 -Mode LocalPort -DriverInf "C:\Driver\x86\driver.inf" -SetDefault -TestPage
   ```

---

## 🔍 Diagnostics & Verification

If connection issues occur or you wish to audit network readiness without changing system settings, run the read-only diagnostic utility:

```powershell
# Check local printer readiness on the current PC:
.\tools\03-Test-PrinterShare.ps1

# Check end-to-end connectivity from Client to Host:
.\tools\03-Test-PrinterShare.ps1 -Server HOST-PC-NAME -ShareName EPSON-L120
```

This diagnostic script validates:
- SMB port (445) and RPC endpoint mapper (135) reachability.
- Status of key background services: `Spooler`, `LanmanServer`, `FDResPub`, etc.
- Network Profile Category (Private vs. Public).
- Windows Firewall rules for File and Printer Sharing.
- Printer Driver Type (Type 3 vs. Type 4).
- Point and Print registry policy mitigations.

---

## 🌳 Troubleshooting Tree

When a printer is missing or nothing prints, follow the decision tree in
[`docs/troubleshooting.en.md`](docs/troubleshooting.en.md) (Bahasa Indonesia:
[`docs/troubleshooting.md`](docs/troubleshooting.md)). It includes a Mermaid
flowchart, actual menu/Doctor output samples, and a symptom → action table.

Always start with the safe step: run `Menu.ps1 -Doctor` on the affected PC. For
errors `0x0000011b`/`0x00000bc4`, use HOST → `4` REPAIR; if you want to undo it,
HOST → `5` ROLLBACK shows automatic `[OK]`/`[WARN]` verification.

---

## 🔄 Rollback (Restore Defaults)

Whenever a host script runs, a complete backup state is saved to `C:\ProgramData\PrinterShare\logs\`.

To revert all modifications back to their original state:

```powershell
# For Windows 10 / Windows 11 Hosts:
.\tools\05-Rollback.ps1

# For Windows 7 Hosts:
.\tools\05-Rollback-Win7.ps1
```

---

## 🛠️ Common Troubleshooting & Error Codes

| Error Code / Symptom | Root Cause | Verified Resolution |
|---|---|---|
| **`0x0000011b`** | Host enforces RPC spooler encryption (*PrintNightmare hardening*). | Run the Host script with `-AllowLegacyWin7`, or execute `tools\04-Fix-LegacyCompat.ps1 -AllowLegacyWin7` on the Host. |
| **`0x00000bc4`** | Client cannot locate or install the remote printer driver (*Point and Print policy*). | On Host: add `-AllowLegacyWin7`. On Client: ensure vendor driver is pre-installed or use `-Mode Legacy`. |
| **`0x00000709`** | Default printer assignment failed or spooler process hung. | Restart the Print Spooler (`Restart-Service Spooler`) on both Host and Client, then retry connection. |
| **`0x0000007e`** | Driver architecture mismatch (64-bit Host vs 32-bit Client). | On 32-bit Windows 7 client, use `02-Connect-Win7.ps1` with `-Mode LocalPort` and specify the 32-bit INF file. |
| **`Access Denied / 0x00000005`** | Network authentication rejected / Host requires credentials. | Create a local password-protected account on Host and connect using `-SaveCredential` on Client. |
| **Ports 445 / 135 Filtered** | Network Profile is set to *Public* or Windows Firewall is blocking traffic. | The host script automatically switches the active profile to *Private* and enables File & Printer Sharing rules. |
| **Printer Missing After Update** | Windows Update refreshed RPC spooler policies or network device cache. | Re-run the client connection script with the `-Repair` parameter. |
| **Windows 11 24H2 Connection Fails** | Stricter Windows 11 24H2 security blocks anonymous guest access over SMB. | Disable guest fallbacks; configure a named user account with password on the Host and use `-SaveCredential` on the Client. |
| **Windows 11 Cannot Share** | *Windows Protected Print Mode* is turned on. | Disable it in `Settings` → `Bluetooth & devices` → `Printers & scanners`. |

---

## 🔒 Security Principles

1. **No Insecure SMB1**: While backward compatible with Windows 7, this toolkit communicates exclusively over **SMB2/SMB3**. Insecure SMB1 is never enabled.
2. **Opt-in Legacy Compatibility**: Compatibility relaxations such as `-AllowLegacyWin7` and `-AllowGuest` are strictly opt-in flags.
3. **Driver Isolation via LocalPort**: 32-bit clients use local vendor drivers rather than pulling unsigned or mismatched drivers from the Host.
4. **Complete Auditability & Rollback**: Every registry change, firewall rule adjustment, and service configuration is logged and fully reversible.
5. **No Password on the Command Line**: host credentials are never passed as command-line arguments. The batch script requests the password silently (`net use ... *`), while `-SaveCredential` stores it in Windows Credential Manager via the `CredWrite` API (instead of `cmdkey /pass:`), so the password never shows up in the process list.

---

## 🧪 Development & Testing

Before changing or adding scripts, run the quality checks:

```powershell
.\tools\dev\Test-Scripts.ps1
```

It performs three checks:

1. **Syntax** - parses every `.ps1` file to ensure there are no errors.
2. **PowerShell 2.0 compatibility** - files starting with `#Requires -Version 2.0`
   (menu, Win7 Host, Win7 Client, Win7 Rollback) must avoid PS 3.0+ constructs
   (e.g. `[ordered]`, `Get-CimInstance`, `$PSScriptRoot`, `ConvertFrom-Json`)
   so they keep working on Windows 7.
3. **Lint** - runs `PSScriptAnalyzer` with `PSScriptAnalyzerSettings.psd1`
   (when the module is installed).

Use `-FailOnWarning` to be stricter (warnings count as failures), or
`-SkipLint` to skip the lint stage.

There is also a **Pester test suite** that verifies the menu logic, repository
structure, and the quality checker:

```powershell
.\tests\Run-Tests.ps1
```

The tests run on both Pester 3.x (bundled with Windows PowerShell 5.1) and Pester 5/6.
If Pester is not installed:

```powershell
Install-Module Pester -Scope CurrentUser -Force
```

To measure test coverage of `Menu.ps1` (requires Pester 5.1+):

```powershell
.\tests\Run-Coverage.ps1 -MinimumCoverage 30
```

This runs the whole suite and writes a JaCoCo `coverage.xml` in the repository
root. The default threshold is 30%; CI uses the same threshold and uploads the
report as the `coverage-jacoco` artifact.

GitHub Actions CI (`.github/workflows/ci.yml`) runs the checks, tests, and
coverage automatically on every `push` and `pull request`.

---

## 📄 Contributing & License

Contributions, feedback, and issue reports are welcome! If you encounter an edge case with a specific printer model or Windows update, feel free to submit an issue or pull request.

Distributed under the **MIT License**. Free for personal, academic, and commercial use.
