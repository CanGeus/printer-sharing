# 🌳 Printer Sharing Troubleshooting Tree

Use this guide when a printer is missing, a connection fails, or nothing prints.
Start with the **quick health check** before changing anything — it is read-only.

```powershell
powershell -ExecutionPolicy Bypass -File .\Menu.ps1 -Doctor
powershell -ExecutionPolicy Bypass -File .\Menu.ps1 -Doctor -Server HOST-PC
```

## Decision tree

```mermaid
flowchart TD
    A[Start: printer missing / print fails] --> B[1. Run -Doctor on the affected PC]
    B --> C{Any FAIL in DOCTOR result?}
    C -- yes --> D{Print Spooler stopped?}
    D -- yes --> D1[Start-Service Spooler, then re-run]
    D -- no --> E{Host / port 445 unreachable?}
    E -- yes --> E1[HOST: set network profile Private + allow SMB2 firewall]
    E1 --> E2[CLIENT: check host name & ping, then -Doctor -Server HOST]
    E -- no --> F{Error 0x0000011b / 0x00000bc4?}
    C -- no --> F
    F -- yes --> G[HOST > menu 4 REPAIR, read the summary, then apply]
    G --> G1{Need to restore previous settings?}
    G1 -- yes --> G2[HOST > menu 5 ROLLBACK; check final verification]
    G1 -- no --> H
    F -- no --> H{Shared printer visible on HOST?}
    H -- no --> H1[HOST > menu 1 > 2 Share a printer]
    H -- yes --> I{Host printers visible from CLIENT?}
    I -- no --> I1[CLIENT > menu 2 > 1 List printers on host]
    I -- yes --> J{Printer installed on CLIENT?}
    J -- no --> J1[CLIENT > menu 2 > 2 Connect; reuse last profile if offered]
    J -- yes --> K{Test page printed?}
    K -- no --> K1[Menu 10 TEST PRINT + check default printer & driver]
    K -- yes --> L[Done - save a report if needed]
```

## Screen captures (actual output)

### Main menu

```text
============================================================
                 PRINTER SHARING TOOLKIT  v1.0.0
============================================================
  This OS : Windows 10 64-bit
  Shared printers : ip2770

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

### `-Doctor` result

```text
  DOCTOR - Quick health check (read-only)
  [WARN] Administrator rights : Share/repair/rollback operations require Administrator.
  [OK  ] Operating system : Windows 10 64-bit
  [OK  ] Print Spooler service : running

 OK=15  WARN=0  FAIL=0  SKIP=1
 No critical failures.

  DOCTOR finished: 2 OK, 1 warning(s), 0 failure(s).
```

### Final verification after an operation

```text
  FINAL VERIFICATION
  [OK]   Printer "Canon iP2700 series" is now shared.
```

## Symptom → quick action

| Symptom | Likely cause | Menu action |
| --- | --- | --- |
| `0x0000011b` on connect | Microsoft print security update | HOST → `4` REPAIR |
| `0x00000bc4` / driver will not install | Point and Print policy | HOST → `4` REPAIR |
| `0x80070035` / host not found | SMB1/SMB2, firewall, or NetBIOS | Run `-Doctor -Server HOST`; HOST → `1` → `2` (enable NetBIOS for Win7) |
| 32-bit Win7 printer will not install | Driver architecture mismatch | CLIENT → `5` LocalPort mode + 32-bit `.inf` |
| Printer disappears after reboot | Share is not persistent | HOST → `9` STATUS, then `1` → `2` again |
| Spooler stopped | Print service is down | `-Doctor` then `Start-Service Spooler` |
| Unsure after a repair | Registry values differ from expectation | HOST → `5` ROLLBACK (automatic verification) |

## Send a report to IT support

1. Run `Menu.ps1 -Doctor -Server HOST-PC`, or choose menu `3` DIAGNOSE and answer **y** when asked to save a report.
2. The file is saved to `%ProgramData%\PrinterShare\logs\diagnosa-<timestamp>.txt`.
3. Include the toolkit version (menu `9`) and the Windows version shown by `-Doctor`.

Bahasa Indonesia version: [troubleshooting.md](troubleshooting.md).
