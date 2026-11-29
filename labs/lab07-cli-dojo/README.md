# Lab 7 — CLI dojo

Pair: Aubakirova Samira
Driver first half: Aubakirova  
Machine: macOS host (UTM), Windows 11 guest (`WIN-BRC62007064`)  
Date: 29.11.2026

## What I did

```cmd
mkdir C:\dojo\logs
for /l %i in (1,1,30) do @echo INFO user%i login ok >> C:\dojo\logs\app.log
for /l %i in (1,1,7) do @echo ERROR disk quota exceeded for user%i >> C:\dojo\logs\app.log
for /l %i in (1,1,4) do @echo WARN slow response for user%i >> C:\dojo\logs\app.log
(echo 72 zarina& echo 95 aidos& echo 61 bekzat& echo 88 dana& echo 79 timur) > C:\dojo\scores.txt
type C:\dojo\scores.txt && dir C:\dojo\logs

72 zarina
95 aidos
61 bekzat
88 dana
79 timur
1,071 app.log

## Result

| # | Challenge | Command | Time |
| --- | --- | --- | --- |
| 1 | Print the full path of the directory you are in. | `cd` | 00:02 |
| 2 | Show the name of this computer and the account you are logged in as. | `echo %COMPUTERNAME%\%USERNAME%` | 00:05 |
| 3 | With one command, create `C:\dojo\logs\old` and `C:\dojo\backup`. | `mkdir C:\dojo\logs\old C:\dojo\backup` | 00:07 |
| 4 | With one line, create `C:\dojo\notes.txt` containing “dojo started” on the first line and the current time on the second. | `(echo dojo started& echo %TIME%) > C:\dojo\notes.txt` | 00:10 |
| 5 | Show the full path of the `ping` program that runs when you type `ping`. | `where ping` | 00:11 |
| 6 | Show your IPv4 address, default gateway and DNS servers — and no other lines of `ipconfig`’s output. | `ipconfig /all \| findstr /R /C:"IPv4 Address" /C:"Default Gateway" /C:"DNS Servers"` | 00:18 |
| 7 | Save the list of running processes to `C:\dojo\procs.txt`, then print how many lines the file has. | `tasklist > C:\dojo\procs.txt && find /c /v "" C:\dojo\procs.txt` | 00:21 |
| 8 | Start Notepad from the shell, find its PID, and end it by PID. | `start notepad.exe && timeout /t 1 >nul && for /f "tokens=2" %i in ('tasklist /nh /fi "imagename eq notepad.exe"') do @taskkill /pid %i` | 00:24 |
| 9 | Print only the ERROR lines of `app.log`. | `findstr /B "ERROR" C:\dojo\logs\app.log` | 00:25 |
| 10 | Print how many lines of `app.log` are not INFO lines. A number, not the lines. | `findstr /V /B "INFO" C:\dojo\logs\app.log \| find /c /v ""` | 00:26 |
| 11 | Copy `app.log` into `C:\dojo\backup`, then show the size of both copies with one `dir` command. | `copy C:\dojo\logs\app.log C:\dojo\backup\ && dir C:\dojo\logs\app.log C:\dojo\backup\app.log` | 00:28 |
| 12 | Run `dir C:\nothing-here` so that nothing appears on screen and the error message ends up in `C:\dojo\errors.txt`. | `dir C:\nothing-here >nul 2> C:\dojo\errors.txt` | 00:31 |
| 13 | In one line: ping your gateway once and print “gateway OK” if it answers, otherwise “gateway DOWN”. Nothing else on screen. | `for /f "tokens=3" %g in ('route print 0.0.0.0 ^\| findstr "\<0.0.0.0\>"') do @ping -n 1 %g >nul 2>&1 && echo gateway OK \|\| echo gateway DOWN` | 00:33 |
| 14 | Print every line of `app.log` that mentions `user1`, case-insensitive, with line numbers. Explain why there is more than one. | `findstr /I /N "user1" C:\dojo\logs\app.log` | 00:35 |
| 15 | Print `scores.txt` sorted from the highest score to the lowest. | `sort /R C:\dojo\scores.txt` | 00:36 |
| 16 | List only the processes using more than 50 MB of memory. | `tasklist /fi "memusage gt 51200"` | 00:37 |
| 17 | Find which process is listening on TCP port 135. Give its name, not just its PID. | `for /f "tokens=5" %p in ('netstat -ano ^\| findstr /R "TCP.*:135 .*LISTENING"') do @tasklist /fi "pid eq %p"` | 00:39 |
| 18 | Make the name `dojo.test` resolve to `127.0.0.1` on this machine, prove it with `ping`, then undo the change and prove that too. | `copy %SystemRoot%\System32\drivers\etc\hosts %SystemRoot%\System32\drivers\etc\hosts.bak && echo 127.0.0.1 dojo.test>> %SystemRoot%\System32\drivers\etc\hosts && ipconfig /flushdns && ping -n 1 dojo.test && move /Y %SystemRoot%\System32\drivers\etc\hosts.bak %SystemRoot%\System32\drivers\etc\hosts && ipconfig /flushdns && ping -n 1 dojo.test` | 00:46 |
| 19 | List every file (not directory) under `C:\dojo`, including subfolders, with its path and its size in bytes. | `for /r C:\dojo %f in (*) do @echo %~zf %f` | 00:48 |
| 20 | Mirror `C:\dojo\logs` to `C:\dojo\backup\logs` with a log file at `C:\dojo\robocopy.log`. Add a file to the source, mirror; delete it, mirror; mirror once more. Print the exit code after each run and explain each one. | `robocopy C:\dojo\logs C:\dojo\backup\logs /MIR /LOG:C:\dojo\robocopy.log` (repeated across add/delete/no-change cycles; exit codes checked via `%ERRORLEVEL%`) | 00:52 |
Explanations:
#14: findstr matches substrings rather than whole words by default, so "user1" matches user1 (lines 1, 31, 38) as well as user10–user19 (lines 10–19), returning 13 lines.
#20: robocopy exit codes: 1 (files copied on initial mirror), 1 (new file extra.txt copied), 2 (extra file extra.txt purged from destination via /MIR), 0 (directories already in sync, no changes).
## What did not work the first time
Filtering netstat -ano with findstr ":135" in challenge #17 returned several unrelated processes (lsass.exe, wininit.exe, spoolsv.exe, services.exe) alongside svchost.exe. It turned out :135 matched any port number containing 135 as a substring. Replacing the pattern with findstr /R "TCP.*:135 .*LISTENING" isolated TCP port 135 (svchost.exe, PID 1744). Additionally, chaining all four robocopy runs in challenge #20 on one line printed 1 four times because cmd.exe expands %ERRORLEVEL% at parse time; running each step sequentially revealed the true exit codes (1, 1, 2, 0).

## Evidence
- [evidence/output-all-challenges.txt](evidence/output-all-challenges.txt) — raw command outputs and error logs for all 20 challenges (#01–#20).
- [evidence/screenshots/ch01.png](evidence/screenshots/ch01.png) — terminal screenshot proving Challenge #01 (`cd` showing current directory path).
- [evidence/screenshots/ch02.png](evidence/screenshots/ch02.png) — terminal screenshot proving Challenge #02 (`echo %COMPUTERNAME%\%USERNAME%` showing host and account names).
- [evidence/screenshots/ch03.png](evidence/screenshots/ch03.png) — terminal screenshot proving Challenge #03 (`mkdir` creating `C:\dojo\logs\old` and `C:\dojo\backup` in one command).
- [evidence/screenshots/ch04.png](evidence/screenshots/ch04.png) — terminal screenshot proving Challenge #04 (creating `C:\dojo\notes.txt` with text and current time on one line).
- [evidence/screenshots/ch05.png](evidence/screenshots/ch05.png) — terminal screenshot proving Challenge #05 (`where ping` showing full path to `PING.EXE`).
- [evidence/screenshots/ch06.png](evidence/screenshots/ch06.png) — terminal screenshot proving Challenge #06 (`ipconfig /all | findstr` filtering IPv4, default gateway, and DNS servers).
- [evidence/screenshots/ch07.png](evidence/screenshots/ch07.png) — terminal screenshot proving Challenge #07 (saving `tasklist` to `C:\dojo\procs.txt` and counting its 164 lines).
- [evidence/screenshots/ch08.png](evidence/screenshots/ch08.png) — terminal screenshot proving Challenge #08 (starting Notepad, finding PID 1540, and terminating it via `taskkill`).
- [evidence/screenshots/ch09.png](evidence/screenshots/ch09.png) — terminal screenshot proving Challenge #09 (`findstr /B "ERROR"` filtering only error lines from `app.log`).
- [evidence/screenshots/ch10.png](evidence/screenshots/ch10.png) — terminal screenshot proving Challenge #10 (counting the 11 non-INFO lines in `app.log`).
- [evidence/screenshots/ch11.png](evidence/screenshots/ch11.png) — terminal screenshot proving Challenge #11 (copying `app.log` to `C:\dojo\backup` and checking both sizes with one `dir`).
- [evidence/screenshots/ch12.png](evidence/screenshots/ch12.png) — terminal screenshot proving Challenge #12 (suppressing stdout and redirecting stderr of `dir C:\nothing-here` to `C:\dojo\errors.txt`).
- [evidence/screenshots/ch13.png](evidence/screenshots/ch13.png) — terminal screenshot proving Challenge #13 (one-line gateway ping check outputting `gateway OK`).
- [evidence/screenshots/ch14.png](evidence/screenshots/ch14.png) — terminal screenshot proving Challenge #14 (case-insensitive search for `user1` in `app.log` with line numbers).
- [evidence/screenshots/ch15.png](evidence/screenshots/ch15.png) — terminal screenshot proving Challenge #15 (`sort /R` sorting `scores.txt` from highest to lowest).
- [evidence/screenshots/ch16.png](evidence/screenshots/ch16.png) — terminal screenshot proving Challenge #16 (`tasklist /fi "memusage gt 51200"` listing processes using over 50 MB).
- [evidence/screenshots/ch17.png](evidence/screenshots/ch17.png) — terminal screenshot proving Challenge #17 (identifying `svchost.exe` listening on TCP port 135).
- [evidence/screenshots/ch18.png](evidence/screenshots/ch18.png) — terminal screenshot proving Challenge #18 (resolving `dojo.test` to `127.0.0.1` via `hosts`, pinging it, reverting, and verifying failure).
- [evidence/screenshots/ch19.png](evidence/screenshots/ch19.png) — terminal screenshot proving Challenge #19 (`for /r` listing all files under `C:\dojo` with byte sizes and full paths).
- [evidence/screenshots/ch20.png](evidence/screenshots/ch20.png) — terminal screenshot proving Challenge #20 (`robocopy /MIR` synchronization cycles with logging and exit codes).
