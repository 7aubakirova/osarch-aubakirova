# Diagnostic Transcript — Ubuntu Linux (`bash`)

| Command | Expected | Got | Concluded |
| :--- | :--- | :--- | :--- |
| `ping -c 2 google.com` | Two ICMP replies from `google.com` | Failure resolving/reaching host | Symptom confirmed: external name reachability is broken. |
| `cat /etc/resolv.conf` | Valid nameserver entry | `nameserver 127.0.0.53` (systemd-resolved stub) | **Dead end:** local DNS configuration looks standard, so DNS is probably not the root cause yet. |
| `ip addr show enp0s1` | Interface `UP` with `192.168.64.x` address | `state UP`, `inet 192.168.64.2/24` | **Dead end:** network adapter and local IP lease are working normally (which also explains why SSH stayed connected). |
| `ping -c 2 8.8.8.8` | Two ICMP replies from `8.8.8.8` | `ping: connect: Network is unreachable` | Rules out DNS completely: the machine cannot send packets outside the local `192.168.64.0/24` subnet at all. |
| `ip route` | A `default via 192.168.64.1` line | Only `192.168.64.0/24 dev enp0s1` and `192.168.64.1 dev enp0s1` — **no default route** | Root cause found: the default gateway route is missing from the routing table. |
| `sudo ip route add default via 192.168.64.1 dev enp0s1` | Default route restored with no error | Succeeded (no error output) | Default route added back to the kernel routing table. |
| `ip route` | `default via 192.168.64.1 dev enp0s1` present | `default via 192.168.64.1 dev enp0s1` shown | Fix confirmed in the routing table. |
| `ping -c 2 8.8.8.8` | `0% packet loss` | `2 packets transmitted, 2 received, 0% packet loss` | IP routing to the internet works again. |
| `ping -c 2 google.com` | `0% packet loss` | `2 packets transmitted, 2 received, 0% packet loss` | Both DNS resolution and internet connectivity are fully restored. |

