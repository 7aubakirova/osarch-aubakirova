# Labs 11 + 12 — One tool, two shells, one new employee

Name: Aubakirova Samira  
Machine: macOS host (UTM), Ubuntu Linux guest (`lab01-ubuntu`), Windows 11 guest (`Windows PowerShell 5.1`)  
Date: 27.12.2026

## 1. How to run it

| # | Entry | bash (`scripts/tool.sh`) | PowerShell (`scripts/tool.ps1`) |
| --- | --- | --- | --- |
| — | Interactive menu | `./scripts/tool.sh` | `.\scripts\tool.ps1` |
| 1 | Disk usage | `./scripts/tool.sh disk` | `.\scripts\tool.ps1 -Action Disk` |
| 2 | Who is logged on | `./scripts/tool.sh users` | `.\scripts\tool.ps1 -Action Users` |
| 3 | Show one account and its groups | `./scripts/tool.sh check dabenova` | `.\scripts\tool.ps1 -Action Check -UserName dabenova` |
| 4 | Onboard a new employee | `sudo ./scripts/tool.sh newuser dabenova` | `.\scripts\tool.ps1 -Action NewUser -UserName dabenova` (as Administrator) |

## 2. End state (Lab 12)

| Item | Linux | Windows | Why (least privilege) |
| --- | --- | --- | --- |
| Account | `dabenova` | `dabenova` | Dedicated personal account so every action is traceable to one employee. |
| Groups | `dabenova` (primary) + `staff` | `Users` + `staff` | Primary group isolates the user's own files; `staff` grants shared access to ordinary employee resources; `Users` is the standard non-admin Windows group needed to log on and run regular programs. |
| Administrator rights | Not in `sudo` | Not in `Administrators` | Least privilege: an ordinary employee does not need root/admin rights to do their job, which limits damage from mistakes or compromised credentials. |
| Home directory | `/home/dabenova`, mode `750` | Created at first logon | Mode `750` lets the owner read/write/enter and the group read/enter, while blocking all other local users from browsing personal files. |
| Password | Set at onboarding, forced change at first login (`chage -d 0`) | Set at onboarding, forced change at first logon (`/logonpasswordchg:yes`) | Prevents the admin who created the account from knowing the employee's permanent password. |

## 3. Which shell was easier

- **Disk usage (`disk`):** bash was slightly easier because `df -h` prints a single compact table in human-readable units immediately, while PowerShell's `Get-PSDrive -PSProvider FileSystem` also returned network/virtual mappings (`Z:`) and needed `Out-File` formatting for the scheduled log.
- **Logged-on users (`users`):** bash was easier because `who` is a simple built-in command with clean, predictable columns, whereas `quser` on Windows is a legacy external executable that behaves differently depending on session type.
- **Check account (`check`):** bash was much easier because `id "$user"` prints the UID, primary group, and every supplementary group cleanly on one line; in PowerShell, `net user $UserName` outputs a long multi-section text block where `Local Group Memberships` has to be read out visually.
- **Onboard new employee (`newuser`):** PowerShell was slightly more readable because cmdlets like `Get-LocalUser`, `New-LocalGroup`, `New-LocalUser`, and `Add-LocalGroupMember` are self-documenting verb-noun commands with a built-in `-AsSecureString` password prompt; however, forcing a password change at first logon still required calling the legacy `net user /logonpasswordchg:yes` command, whereas in bash `useradd`, `chmod`, `passwd`, and `chage -d 0` are compact and consistent.

## 4. What did not work the first time

- During Linux onboarding, I initially typed the *new* employee password at the `[sudo: authenticate] Password:` prompt instead of my own `aubakirova7` account password, causing two authentication failures before entering my sudo password and then setting the password for `dabenova`.
- In Windows PowerShell, I accidentally pasted an instruction line after `Stop-Transcript`, which produced a harmless parse error outside the transcript file.
- Before recording, I ensured `tool.sh` had `set -euo pipefail`, an `ERR` trap, quoted variables, and passed `shellcheck` with `exit 0`.

## Evidence

- [evidence/session-linux.txt](evidence/session-linux.txt) — menu, entries 1–3, `-h`, three bad-input calls (`exit 2`), and all four onboarding runs (`before`, `newuser`, `after`, second-run refusal `exit 3`).
- [evidence/session-windows.txt](evidence/session-windows.txt) — `Get-Help .\scripts\tool.ps1 -Examples`, entries 1–3, bad-input calls, and all four onboarding runs (`before`, `NewUser`, `after`, second-run refusal `exit 3`).
- [evidence/shellcheck.txt](evidence/shellcheck.txt) — clean ShellCheck output for `scripts/tool.sh` (`exit 0`).
- [evidence/scheduled.txt](evidence/scheduled.txt) — `crontab -l` + `~/disk.log` (Linux) and `Get-ScheduledTaskInfo Lab11-Disk` (`LastTaskResult : 0`) + `C:\lab\disk.log` (Windows).
