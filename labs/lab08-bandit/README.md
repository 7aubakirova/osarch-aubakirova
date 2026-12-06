# Lab 8 — Bandit 0–12, and your first bash script
Pair: Aubakirova (solo) Driver first half: Aubakirova
Machine: MacBook Air (macOS), remote SSH target bandit.labs.overthewire.org:2220
Date: 06.12.2026

## What I did
Connected to OverTheWire Bandit levels 0–12 via SSH on port 2220, solved each level without storing any passwords in the repository, and built an executable `scripts/bandit.sh` wrapper validated with ShellCheck.

### Levels 0–12 commands and reasoning
- **Level 0:** `ssh -p 2220 bandit0@bandit.labs.overthewire.org` — Connects to the initial Bandit wargame host on custom SSH port 2220 using the starter credentials.
- **Level 0 → 1:** `cat readme` — Reads the plain-text `readme` file in the home directory to retrieve the password for `bandit1`.
- **Level 1 → 2:** `cat ./-` — Uses a relative path prefix `./` so `cat` treats the dash-named file `-` as a filename rather than standard input.
- **Level 2 → 3:** `cat "./--spaces in this filename--"` — Quotes the filename and prefixes `./` so the shell passes spaces and leading dashes as a single literal path argument.
- **Level 3 → 4:** `cat inhere/...Hiding-From-You` — Reads the dot-prefixed hidden file inside the `inhere` directory that was revealed with `ls -la`.
- **Level 4 → 5:** `file inhere/*` and `cat inhere/-file07` — Identifies which file inside `inhere` contains readable ASCII text rather than binary data before printing it.
- **Level 5 → 6:** `find inhere -type f -size 1033c ! -executable -exec cat {} +` — Locates the single non-executable regular file with an exact size of 1033 bytes across nested directories and prints its content.
- **Level 6 → 7:** `find / -user bandit7 -group bandit6 -size 33c 2>/dev/null -exec cat {} +` — Searches the entire filesystem for a 33-byte file owned by `bandit7` and group `bandit6` while discarding permission-denied errors.
- **Level 7 → 8:** `grep -w "millionth" data.txt` — Filters the large `data.txt` dictionary file for the exact line containing the keyword `millionth`.
- **Level 8 → 9:** `sort data.txt | uniq -u` — Sorts all lines in `data.txt` alphabetically so `uniq -u` can isolate the single line that occurs only once.
- **Level 9 → 10:** `strings data.txt | grep -E "^={2,}"` — Extracts printable character sequences from a binary file and filters for human-readable lines preceded by multiple `=` characters.
- **Level 10 → 11:** `base64 -d data.txt` — Decodes the Base64-encoded payload stored in `data.txt` back into readable ASCII text.
- **Level 11 → 12:** `tr 'A-Za-z' 'N-ZA-Mn-za-m' < data.txt` — Reverses the ROT13 substitution cipher by shifting all uppercase and lowercase Latin letters by 13 positions.
- **Level 12 → 13:** `xxd -r data.txt > data.bin` followed by iterative `file`, `gunzip`, `bunzip2`, and `tar -xf` inside `/tmp` — Reconstructs a binary archive from a hex dump in a writable temporary directory and peels away nested gzip, bzip2, and tar layers until reaching plain ASCII text.

### Helper script (`scripts/bandit.sh`)
```bash
chmod +x scripts/bandit.sh
./scripts/bandit.sh 5
shellcheck scripts/bandit.sh
```

## Result
All 13 Bandit levels (`bandit0` through `bandit12`, unlocking `bandit13`) were completed, and `scripts/bandit.sh` connects dynamically to any requested level number while rejecting missing or non-numeric arguments and passing `shellcheck` with zero warnings.

## What did not work the first time
On Level 12, unpacking `data.txt` directly in the home directory failed because `bandit12` does not have write permissions in `~`, and a manual layer-by-layer extraction stopped at `data8.bin` which turned out to be one final `gzip` layer (`data9.bin`) rather than plain text. Copying `data.txt` into a dedicated directory under `/tmp` and checking `file` after every decompression step resolved both the permission error and the nested archive layers.

## Evidence
- [evidence/script-run-level-5.txt](evidence/script-run-level-5.txt) — Terminal transcript showing `./scripts/bandit.sh 5` connecting to Level 5 and solving it.
- [evidence/script-run-no-argument.txt](evidence/script-run-no-argument.txt) — Terminal output proving the script refuses to run with a clear error message when called without a valid numeric level argument.
- [evidence/shellcheck-clean.txt](evidence/shellcheck-clean.txt) — Output of `shellcheck scripts/bandit.sh` confirming zero warnings or style findings.
