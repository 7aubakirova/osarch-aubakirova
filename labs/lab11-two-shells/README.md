# Lab 11 — One tool, two shells

Name: Aubakirova Samira
Machine: macOS host (UTM), Ubuntu Linux guest (`lab01-ubuntu`), Windows 11 guest (`pwsh`)
Date: 22.12.2026

## What I did

Built the same 4-entry system administration menu tool twice — once in bash (`scripts/tool.sh`) and once in PowerShell (`scripts/tool.ps1`). Both scripts display an interactive menu when called with no arguments, execute a single action and exit when called with arguments (for scheduled runs), and validate bad input with clear error messages and exit code `2`.

On Linux (Ubuntu, connected via SSH from macOS):
- Wrote `scripts/tool.sh` with `set -euo pipefail`, quoted variables, and an `ERR` trap reporting `$LINENO` and `$BASH_COMMAND`.
- Verified all four actions and bad-input handling, redirecting output to `evidence/`.
- Checked `scripts/tool.sh` with `shellcheck` until it exited with `0` and no warnings.
- Scheduled `tool.sh disk` in `cron` (`* * * * *`) and confirmed repeated runs in `~/lab11-cron.log` and `journalctl -u cron`.

On Windows 11 (Administrator PowerShell 7):
- Wrote `scripts/tool.ps1` with `param()`, `$ErrorActionPreference = 'Stop'`, and explicit validation.
- Verified all four actions and bad-input handling (`exit code: 2`).
- Registered and ran a Scheduled Task (`Lab11-Disk`) calling `pwsh -NoProfile -File ... -Action disk` and confirmed `LastTaskResult : 0`.

## Result

| Menu entry | bash (`tool.sh`) | PowerShell (`tool.ps1`) |
| :--- | :--- | :--- |
| Disk usage | `df -h` | `Get-PSDrive -PSProvider FileSystem \| Format-Table -AutoSize` |
| 10 largest files under a path | `find "$target" -type f -exec du -h {} + 2>/dev/null \| sort -rh \| head -n 10` | `Get-ChildItem -Path $TargetPath -File -Recurse -ErrorAction SilentlyContinue \| Sort-Object Length -Descending \| Select-Object -First 10 FullName, Length \| Format-Table -AutoSize` |
| Last 20 log entries | `journalctl -n 20 --no-pager` | `Get-WinEvent -LogName System -MaxEvents 20 \| Select-Object TimeCreated, Id, LevelDisplayName, ProviderName \| Format-Table -AutoSize` |
| Logged-on users | `who` | `quser` (fallback: `Get-CimInstance Win32_ComputerSystem \| Select-Object UserName`) |

### Shell Comparison (PowerShell vs. bash)

PowerShell was noticeably easier for finding the **10 largest files** and reading the **last 20 log entries** because it passes structured objects through the pipeline instead of plain text: `Sort-Object Length -Descending` sorts directly on the numeric `Length` property, and `Select-Object TimeCreated, Id, LevelDisplayName, ProviderName` picks exact fields from `Get-WinEvent` without parsing text columns. In bash, finding the 10 largest files required chaining four separate text utilities (`find`, `du -h`, `sort -rh`, and `head -n 10`) and redirecting permission errors with `2>/dev/null`. Conversely, bash was simpler and faster for **disk usage** and **logged-on users**, where `df -h` and `who` are single, concise commands that produce clean output out of the box, whereas PowerShell needed `Format-Table -AutoSize` and a `try/catch` fallback from `quser` to `Get-CimInstance Win32_ComputerSystem`.

## What did not work the first time

When installing `shellcheck` on Ubuntu via `apt`, the update failed with `Release file ... is not valid yet` because the VM's clock was behind by about two days (stuck on Dec 20 instead of Dec 22). Setting the clock with `sudo date -u -s "2026-12-22 06:20:00"` fixed `apt update` and allowed `shellcheck` to install and pass with `exit code: 0`.

## Evidence

- [evidence/session-bash.txt](evidence/session-bash.txt) — output of all four menu actions in `tool.sh` on Ubuntu.
- [evidence/session-powershell.txt](evidence/session-powershell.txt) — output of all four menu actions in `tool.ps1` on Windows 11.
- [evidence/bad-input-handling.txt](evidence/bad-input-handling.txt) — bash bad-input tests (unknown entry and missing path) returning clear errors and exit code `2`.
- [evidence/bad-input-ps.txt](evidence/bad-input-ps.txt) — PowerShell bad-input tests (unknown entry and missing path) returning clear errors and exit code `2`.
- [evidence/shellcheck-clean.txt](evidence/shellcheck-clean.txt) — ShellCheck output for `scripts/tool.sh` confirming zero warnings (`exit code: 0`).
- [evidence/scheduled-run-proof.txt](evidence/scheduled-run-proof.txt) — `crontab -l`, `~/lab11-cron.log`, and `journalctl -u cron` proving the Linux scheduled job fired.
- [evidence/scheduled-run-ps.txt](evidence/scheduled-run-ps.txt) — `Get-ScheduledTask` and `Get-ScheduledTaskInfo` proving `Lab11-Disk` ran with `LastTaskResult : 0`.
