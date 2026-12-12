# Lab 9 — The help-system scavenger hunt

Pair: Aubakirova Samira (Solo)  
Driver first half: Aubakirova  
Machine: macOS host (UTM), Windows 11 guest (`WIN-BRC62007064`)  
Date: 13.12.2026

## Environment Verification

    $PSVersionTable.PSVersion
    Update-Help -UICulture en-US -ErrorAction SilentlyContinue
    Get-Help Get-ChildItem -Examples

---

## Step 1 & Step 2 — Fifteen Questions and Help-System Paths

### Q1
**Question:** Which cmdlet stops a running service, and which parameter stops it even when other services depend on it?  
**Answer:** The `Stop-Service` cmdlet stops a running service, and the `-Force` parameter stops a service that has dependent services.  
**Path:** `Get-Command *service*` → `Get-Help Stop-Service -Examples` → `Get-Help Stop-Service -Parameter Force`

### Q2
**Question:** Which single command lists every command whose noun is Process?  
**Answer:** `Get-Command -Noun Process`  
**Path:** `Get-Help Get-Command` → `Get-Help Get-Command -Parameter Noun` → `Get-Command -Noun Process`

### Q3
**Question:** Which parameter of Get-ChildItem makes it go into subfolders, and which one limits how many levels deep it goes?  
**Answer:** `-Recurse` makes `Get-ChildItem` search into subfolders, and `-Depth` (taking a `uint32` integer) limits how many subdirectory levels are included in the recursion.  
**Path:** `Get-Help Get-ChildItem -Examples` → `Get-Help Get-ChildItem -Full` → `Get-Help Get-ChildItem -Parameter Recurse, Depth`

### Q4
**Question:** How do you make Get-ChildItem list hidden files only?  
**Answer:** Use `Get-ChildItem -Hidden` (or `Get-ChildItem -Attributes Hidden`, or `-Force -Attributes Hidden` to include hidden system items).  
**Path:** `Get-Help Get-ChildItem -Parameter *` → `Get-Help Get-ChildItem -Parameter Hidden` → `Get-Help Get-ChildItem -Parameter Attributes`

### Q5
**Question:** Which cmdlets stand behind the aliases `?`, `%` and `sort`?  
**Answer:** `?` is an alias for `Where-Object`, `%` is an alias for `ForEach-Object`, and `sort` is an alias for `Sort-Object`.  
**Path:** `Get-Command *alias*` → `Get-Help Get-Alias -Examples` → `Get-Alias ?, %, sort`

### Q6
**Question:** Which cmdlet and parameter show only the last 10 lines of a text file?  
**Answer:** `Get-Content` with the `-Tail 10` parameter (alias `-Last 10`).  
**Path:** `Get-Command *content*` → `Get-Help Get-Content -Examples` → `Get-Help Get-Content -Parameter Tail`

### Q7
**Question:** Which `about_` topic explains comparison operators, and which operator tests equality case-sensitively?  
**Answer:** The `about_Comparison_Operators` help topic explains them, and `-ceq` tests equality case-sensitively.  
**Path:** `Get-Help about_*comparison*` → `Get-Help about_Comparison_Operators`

### Q8
**Question:** Which property of a process object holds the memory it is using? Show how you found the name.  
**Answer:** Process objects expose several memory properties (`WorkingSet` / `WS` for physical working-set memory in bytes, `WorkingSet64`, `PrivateMemorySize64`, and `VirtualMemorySize64`). Using `Get-Member` on `Get-Process` output shows the `NoteProperty`/`Property` definitions (`WS`, `WorkingSet`, `WorkingSet64`, `PM`).  
**Path:** `Get-Command *member*` → `Get-Help Get-Member -Examples` → `Get-Process | Get-Member -MemberType Properties`

### Q9
**Question:** Write one pipeline that shows the five processes using the most CPU, with only Name and CPU.  
**Answer:** `Get-Process | Sort-Object -Property CPU -Descending | Select-Object -First 5 -Property Name, CPU`  
**Path:** `Get-Help Sort-Object -Examples` → `Get-Help Sort-Object -Parameter Descending` → `Get-Help Select-Object -Examples` → `Get-Help Select-Object -Parameter First, Property`

### Q10
**Question:** Which cmdlet checks whether a TCP port on another host is open, and which parameter takes the port?  
**Answer:** `Test-NetConnection` checks TCP port connectivity on a remote host, and `-Port` specifies the TCP port number (e.g., `Test-NetConnection -ComputerName example.com -Port 443`).  
**Path:** `Get-Command *NetConnection*` → `Get-Help Test-NetConnection -Examples` → `Get-Help Test-NetConnection -Parameter Port`

### Q11
**Question:** Which cmdlet reads a CSV file into objects, and which parameter lets it read a file separated by semicolons?  
**Answer:** `Import-Csv` reads a CSV file into custom objects, and `-Delimiter ';'` specifies a semicolon separator.  
**Path:** `Get-Command *csv*` → `Get-Help Import-Csv -Examples` → `Get-Help Import-Csv -Parameter Delimiter`

### Q12
**Question:** What is the current execution policy on your machine for every scope, and which `about_` topic explains the scopes?  
**Answer:** Running `Get-ExecutionPolicy -List` shows `MachinePolicy: Undefined`, `UserPolicy: Undefined`, `Process: Undefined`, `CurrentUser: Undefined`, and `LocalMachine: RemoteSigned`, and `about_Execution_Policies` explains all scopes and their precedence.  
**Path:** `Get-Command *ExecutionPolicy*` → `Get-Help Get-ExecutionPolicy -Examples` → `Get-Help Get-ExecutionPolicy -Parameter List` → `Get-ExecutionPolicy -List` → `Get-Help about_Execution_Policies`

### Q13
**Question:** Which cmdlet shows the 20 most recent entries of the System event log? (Windows only)  
**Answer:** `Get-WinEvent` with `-LogName System -MaxEvents 20` (the older `Get-EventLog` cmdlet is deprecated/removed in PowerShell 7).  
**Path:** `Get-Command *event*` → `Get-Help Get-EventLog` (not available in PowerShell 7) → `Get-Help Get-WinEvent -Examples` → `Get-Help Get-WinEvent -Parameter LogName, MaxEvents`

### Q14
**Question:** What type of object does `Get-Date` return, and which method gives you the date 30 days from now?  
**Answer:** `Get-Date` returns a `System.DateTime` object, and the `.AddDays(30)` method returns the date 30 days from now (`(Get-Date).AddDays(30)`).  
**Path:** `Get-Help Get-Date` → `Get-Date | Get-Member -MemberType Method`

### Q15
**Question:** Which common parameter makes a cmdlet show what it would do without doing it, and where is it documented?  
**Answer:** The `-WhatIf` common parameter previews what a cmdlet would do without making changes, and it is documented in `about_CommonParameters`.  
**Path:** `Get-Help about_*Common*` → `Get-Help about_CommonParameters`

---

## Step 3 — Three Questions Redone in CMD

### 1. Equivalent of Q3 (List files in subfolders and limit folder depth)
* **CMD Command:** `dir /s` lists files in the specified directory and all subdirectories, but **CMD has no built-in equivalent for `-Depth`** (limiting recursion to *N* levels).
* **CMD Help Path:** `help` → `help | findstr /i "directory"` → `dir /?`
* **How lack of `-Depth` was established:** `dir /?` lists every switch supported by `dir`; `/S` is documented as *"Displays files in specified directory and all subdirectories"*, and no switch exists to restrict recursion depth.

### 2. Equivalent of Q6 (Show only the last 10 lines of a text file)
* **CMD Command:** **CMD has no single built-in command or flag equivalent to `Get-Content -Tail 10`** to print only the last *N* lines of a file directly. (Workarounds require counting lines first with `find /c /v ""` and skipping lines with `more +N` or a `for /f` loop.)
* **CMD Help Path:** `help` → `help | findstr /i "display text line"` → `type /?` → `more /?` → `find /?` → `findstr /?`
* **How lack of a direct equivalent was established:** `type /?` has no switches at all (it prints the entire file); `more /?` only supports `+n` to start displaying *at line n* from the top, and neither `find /?` nor `findstr /?` has a switch to select lines from the end of a file.

### 3. Equivalent of Q10 (Check whether a TCP port on another host is open)
* **CMD Command:** **CMD has no built-in command equivalent to `Test-NetConnection -Port`** for testing whether a TCP port on a remote host is open (`netstat` only inspects local sockets, and `ping` only tests ICMP reachability without ports).
* **CMD Help Path:** `help` → `help | findstr /i "network port tcp"` → `netstat /?` → `ping /?` → `telnet /?`
* **How lack of a built-in equivalent was established:** `netstat /?` shows it only displays local protocol statistics and active/listening TCP/UDP connections on the local machine; `ping /?` shows ICMP echo options only with no port parameter; and `telnet` is not enabled by default on Windows 11.

---

## Step 4 — Closing Paragraph: Which Shell Was Harder and Why

CMD was significantly harder to get answers out of than PowerShell because CMD’s help is fragmented across individual external executables with terse, switch-only screens and no conceptual documentation or object inspection. For Q3, `Get-Help Get-ChildItem -Full` explained `-Recurse` and `-Depth` in complete sentences with parameter types and examples, whereas `dir /?` in CMD is a single flat wall of one-letter switches (`/A`, `/B`, `/S`, `/W`) with zero examples—and proving that CMD has no depth limit required reading the entire `dir /?` output to confirm the absence of a switch. The gap was even sharper in Q6 and Q10: in PowerShell, `Get-Command *content*` and `Get-Command *NetConnection*` immediately surfaced `Get-Content` and `Test-NetConnection` by verb-noun naming, and `-Examples` showed `-Tail 10` and `-Port` in seconds; in CMD, `help` only lists ~85 legacy commands without parameter search, forcing me to inspect `type /?`, `more /?`, `findstr /?`, `netstat /?`, and `ping /?` one by one just to prove that CMD lacks both tailing from the end of a file and built-in TCP port probing.

## What did not work the first time

Initially, running `Get-Help Stop-Service -Examples` and `Get-Help Get-ChildItem -Full` returned only minimal syntax stubs without descriptions or examples because PowerShell 7 ships without offline help files pre-installed. Running `Update-Help -UICulture en-US -ErrorAction SilentlyContinue` from an elevated (`Administrator`) `pwsh` session downloaded the full help documentation and resolved the issue. Additionally, in Q13 I first checked `Get-Help Get-EventLog`, which failed because `Get-EventLog` was deprecated and removed in PowerShell 7; switching to `Get-Command *event*` led to `Get-WinEvent -LogName System -MaxEvents 20`.

## Evidence

- [evidence/cmd-equivalents.txt](evidence/cmd-equivalents.txt) — raw CMD built-in help outputs (`dir /?`, `help`, `more /?`, `netstat /?`) used to answer and verify Q3, Q6, and Q10 in Command Prompt.
