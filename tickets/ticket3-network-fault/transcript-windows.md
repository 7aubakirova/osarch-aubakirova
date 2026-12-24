# Diagnostic Transcript — Windows 11 (`CMD`)

| Command | Expected | Got | Concluded |
| :--- | :--- | :--- | :--- |
| `netsh interface show interface` | Active network adapter name | `Enabled / Connected / Dedicated / Ethernet` | Confirmed active adapter is named `Ethernet`. |
| `ipconfig /all` (checking IPv4 & Gateway) | Valid IPv4 and Default Gateway | `IPv4: 192.168.64.4`, `Default Gateway: 192.168.64.1` | **Dead end:** IP address and gateway are fine, so this is not a missing-route problem like Ubuntu. |
| `ipconfig /all` (checking DNS Servers) | Gateway/DHCP DNS server (`fe80::8047:15ff:fe6c:4764%12`) | `192.0.2.1` listed under DNS Servers | Root cause found: an invalid/non-routable static DNS address (`192.0.2.1`) was configured on `Ethernet`. |
| `( ... ) > windows-diag.txt` (multi-line block) | Combined diagnostic log file created | `The system cannot find the file specified.` | **Dead end:** interactive `CMD` does not handle multi-line parenthesized redirection reliably; switched to single-line `>>` redirection. |
| `netsh interface ipv4 set dns name="Ethernet" source=dhcp` | DNS reverted to automatic DHCP | Completed cleanly | Removed the bad static DNS entry and restored DHCP-assigned DNS. |
| `ipconfig /flushdns` | Resolver cache cleared | `Successfully flushed the DNS Resolver Cache.` | Ensured Windows will not keep using cached failures. |
| `ipconfig /all \| findstr /C:"IPv4" /C:"Default Gateway" /C:"DNS Servers"` | No `192.0.2.1` in DNS list | `DNS Servers: fe80::8047:15ff:fe6c:4764%12` | Confirmed clean DNS configuration. |
| `nslookup google.com` | Resolved IPv4/IPv6 addresses for `google.com` | Returned `173.194.221.102` (and related addresses) | DNS name resolution is working again. |
| `ping -n 2 google.com` | `0% loss` | `Sent = 2, Received = 2, Lost = 0 (0% loss)` | Full connectivity by hostname is restored. |

