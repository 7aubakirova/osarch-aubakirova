# Ticket 3 — The intern cannot see the shared folder

Name: Aubakirova Samira  
Machines: macOS host (UTM), Windows 11 guest (`WIN-BRC62007064`), Ubuntu Linux guest (`lab01-ubuntu`)  
Date: 24.12.2026

## 1. What was asked

> **From:** Madina S. (Accounts)  
> **Subject:** internet not working on the new machines  
> The intern cannot open the shared folder and says the internet is broken. I checked on my machine and everything is fine. Both new computers have the problem. It was working on Friday. Please fix today, we have reporting.

## 2. What was actually needed

The ticket is vague and mixes up two different problems:
- **What is wrong or missing in the request:** “The internet is broken” is a symptom, not a diagnosis, and the intern cannot reach a **shared folder** (which could be a local network issue, a DNS issue, or a permissions/service issue). The message does not say *which* two computers are affected (IP addresses, hostnames, or OS), *which* shared folder path failed, what exact error message appeared, or whether websites load by IP address vs. hostname.
- **What I would have asked Madina:** What is the exact error message when opening the shared folder? Do websites fail to open in a browser too, or only the folder? Did anything change over the weekend (updates, DHCP lease renewal, static config changes)?
- **Assumptions made instead of waiting:** Since both new machines needed to be checked before reporting, I investigated both lab guests (one Windows 11, one Ubuntu Linux) using the command line only (`CMD` and `bash`) and verified both local gateway/IP reachability and external DNS/ICMP connectivity.

## 3. What I did

I diagnosed and repaired both machines from the command line only. Full step-by-step tables (including dead ends) are in [transcript-linux.md](transcript-linux.md) and [transcript-windows.md](transcript-windows.md).

**Ubuntu Linux (`bash`) — missing default route:**
1. Checked `ping -c 2 google.com` (failed) and dead-end checked `/etc/resolv.conf` (`nameserver 127.0.0.53`) and `ip addr show enp0s1` (`192.168.64.2/24`, state `UP` — both normal).
2. Tested `ping -c 2 8.8.8.8` -> `Network is unreachable`, which ruled out DNS.
3. Ran `ip route` and found the default route was missing.
4. Restored the route and verified connectivity:
   - `sudo ip route add default via 192.168.64.1 dev enp0s1`
   - `ip route`
   - `ping -c 2 8.8.8.8`
   - `ping -c 2 google.com`

**Windows 11 (`CMD`) — invalid DNS server (`192.0.2.1`):**
1. Inspected `ipconfig /all` and found valid IPv4 (`192.168.64.4`) and Default Gateway (`192.168.64.1`), ruling out a missing gateway/route.
2. Found an unreachable static DNS server (`192.0.2.1`) configured on adapter `Ethernet`.
3. Reset DNS back to DHCP, flushed the resolver cache, and verified resolution and ping:
   - `netsh interface ipv4 set dns name="Ethernet" source=dhcp`
   - `ipconfig /flushdns`
   - `nslookup google.com`
   - `ping -n 2 google.com`

### Which shell made the search easier (`CMD` vs. `bash`)

`bash` made troubleshooting noticeably easier because its network commands (`ip addr`, `ip route`, `ping`) print short, structured output that can be chained straight through `tee` to save evidence while still watching the terminal live. In `CMD`, `ipconfig /all` outputs a long multi-screen block with verbose labels and IPv6 details that had to be filtered with `findstr`, and multi-line parenthesized redirection `( ... ) > file.txt` failed interactively so each command had to be redirected individually with `>>`.

## 4. Evidence

- [transcript-linux.md](transcript-linux.md) — four-column diagnostic transcript for Ubuntu (`bash`), including dead ends.
- [transcript-windows.md](transcript-windows.md) — four-column diagnostic transcript for Windows 11 (`CMD`), including dead ends.
- [explanation.md](explanation.md) — three-sentence, non-technical explanation of the fault for Madina.
- [evidence/linux-diag.txt](evidence/linux-diag.txt) — raw Ubuntu diagnostic output showing the missing default route and `Network is unreachable`.
- [evidence/linux-fix.txt](evidence/linux-fix.txt) — raw Ubuntu output after restoring the default route, proving `8.8.8.8` and `google.com` respond with `0% packet loss`.
- [evidence/windows-fix.txt](evidence/windows-fix.txt) — raw Windows `CMD` output showing `192.0.2.1` before the fix, DNS reset to DHCP, and working `nslookup` + `ping google.com` after the fix.

## 5. What I would do differently

On Ubuntu, restoring the route with `sudo ip route add default ...` only fixes the problem until the next reboot if the underlying configuration was edited statically; I would also inspect `/etc/netplan/` and reboot the guest to prove persistence. On Windows, I would save the raw diagnostic transcript before running the fix by using a single-command redirect (`>>`) from the start instead of a multi-line `CMD` block that failed silently.
