# Ticket 4 — HR sent a spreadsheet and it is a disaster

Name: Aubakirova Samira  
Machine: Windows 11 guest (`WIN-BRC62007064`), PowerShell 7.7.1 (`pwsh`)  
Date: 27.12.2026

## 1. What was asked

> **From:** Aliya B. (HR)  
> **Subject:** staff list  
> Attached is our staff list. I need it by department with totals, and some people are in there twice I think. Also the names look strange in some places. Could you just clean it up? We will need this every month from now on.

## 2. What was actually needed

The request asks for a **reusable monthly tool** (“every month from now on”), not a one-off spreadsheet cleanup, and several requirements are vague or missing:
- **What defines a duplicate?** The email says “some people are in there twice I think” without specifying the key. I assumed a normalised `Email` address (trimmed, lowercased) is the unique identifier because employee names vary in case and spacing.
- **What counts as “clean”?** “The names look strange” does not specify formatting rules. I normalised `FullName` (trimmed, collapsed double spaces, Title Case), `Department` (mapped `IT`/`it`/`I.T.`/`Information Technology` → `IT`, `FIN`/`finance` → `Finance`, `hr`/`Human Resources` → `HR`, `ops`/`operations` → `Operations`, `SALES`/`sales` → `Sales`), and `HireDate` (converted mixed `dd.MM.yyyy`, `M/d/yyyy`, and `yyyy-MM-dd` formats to ISO `yyyy-MM-dd`).
- **What should happen to unrepairable rows?** The request does not say whether to delete broken rows or keep them. Rather than dropping data silently, I flagged them as `Flagged` with a descriptive `Issues` column in `staff-clean.csv` and displayed them in a separate red section of `staff-report.html`.
- **What “totals” are needed?** I assumed department totals mean **headcount** and **total salary** per department for clean records.
- **Questions I would ask Aliya:** Should flagged records be excluded from the monthly payroll totals until HR fixes them? Are there additional department aliases to expect in future exports?

## 3. What I did

Built a portable PowerShell 7 script (`Build-StaffReport.ps1`) with:
- Mandatory `-InputPath` and `-OutputDir` parameters (no hardcoded machine paths)[span_0](start_span)[span_0](end_span).
- Comment-based help (`.SYNOPSIS`, `.DESCRIPTION`, `.PARAMETER`, `.EXAMPLE`) so `Get-Help .\Build-StaffReport.ps1 -Full` works[span_1](start_span)[span_1](end_span).
- Input validation that writes a clear error to stderr and exits with code `1` when the file is missing (no stack trace)[span_2](start_span)[span_2](end_span).
- Deduplication by normalised email, field normalisation, and explicit flagging of unrepairable rows[span_3](start_span)[span_3](end_span).
- Console summary and two outputs: `output/staff-clean.csv` and `output/staff-report.html` (grouped by department with headcount and salary totals)[span_4](start_span)[span_4](end_span).

### Run Summary

    === HR Staff Report Summary ===
    Rows in:                  47
    Duplicates removed:       5
    Rows flagged:             4
    Clean records written:    38
    CSV output:               .\output\staff-clean.csv
    HTML report:              .\output\staff-report.html

**Flagged (unrepairable) rows kept and counted (4):**
1. `1042` — Invalid `HireDate` (`31.02.2023`, impossible calendar date).
2. `1039` — Missing `Email`.
3. `1041` — Missing `FullName`.
4. `1040` — Missing `Department`.

## 4. Evidence

- [Build-StaffReport.ps1](Build-StaffReport.ps1) — reusable, parameterised PowerShell 7 script.
- [input/staff-raw.csv](input/staff-raw.csv) — original unmodified HR export (47 rows).
- [output/staff-clean.csv](output/staff-clean.csv) — cleaned CSV with `Status` and `Issues` columns.
- [output/staff-report.html](output/staff-report.html) — readable HTML report grouped by department with totals and flagged rows section.
- [evidence/get-help-output.txt](evidence/get-help-output.txt) — proof that `Get-Help .\Build-StaffReport.ps1 -Full` works.
- [evidence/missing-file-error.txt](evidence/missing-file-error.txt) — proof of clean error message and `Exit code: 1` for a missing input file.
- [evidence/run-on-another-machine.txt](evidence/run-on-another-machine.txt) — verified on a second machine/OS (macOS `MacBook-Air-Samira`, `pwsh-preview`), as no partner was available before the deadline.

## 5. What I would do differently

On the first run from an elevated PowerShell prompt (`C:\Windows\System32`), `.NET`'s `[System.IO.File]::WriteAllText()` resolved the relative path `.\output\staff-report.html` against `System32` instead of PowerShell's working directory; resolving `$OutputDir` via `(Resolve-Path -LiteralPath $OutputDir).ProviderPath` fixed this. I also removed the obsolete `-NoTypeInformation` parameter from `Export-Csv` in PowerShell 7. For a future version, I would move the department alias dictionary into an external JSON config file so HR can add new departments without editing the script, and add a basic email format regex check.
