# TOM_TUNNEL

**TOM_TUNNEL** is a comprehensive multi-protocol VPN/Proxy management script for VPS, designed for Debian and Ubuntu servers.

Originally based on community scripts, fully rebranded and enhanced by **DIGITALTOMACADEMI**.

## Features

- **Protocols Supported**:
  - SSH + Stunnel
  - Xray (VLESS, VMess, Trojan) with TCP, WebSocket, gRPC, XHTTP, HTTPUpgrade
  - Hysteria v1 & Hysteria 2
  - ZiVPN
  - UDP Custom
  - SlowDNS
  - SlipStream
  - Nginx, HAProxy, and more

- **Real Quota System**:
  - Set data quota (GB) per account (0 = unlimited)
  - Track used / remaining / percentage
  - Automatic suspension when quota is exceeded
  - Consistent JSON-based storage

- **Professional Menu**:
  - Clean English interface
  - Styled with ━━━━━━━━━━━━━━━━━━━ borders
  - Full account management (create, modify, delete, details)

- **Compatible with**:
  - Debian 11 / 12
  - Ubuntu 20.04 / 22.04 / 24.04
  - x86_64 and ARM64

## Installation

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/DIGITALTOMACADEMI-HUB/ITOM_TUNNEL/main/install.sh)
```

Or manually:

```bash
wget https://raw.githubusercontent.com/DIGITALTOMACADEMI-HUB/ITOM_TUNNEL/main/install.sh
chmod +x install.sh
./install.sh
```

## After Installation

Type `menu` to open the administration panel.

## Quota Management

When creating an account, you will be asked for a quota in GB:
- `0` = Unlimited
- Any positive number = Limited data

Details of each account show:
- Total Quota
- Used
- Remaining
- Percentage

Accounts exceeding their quota are automatically suspended.

## Repository

https://github.com/DIGITALTOMACADEMI-HUB/ITOM_TUNNEL.git

## License

See LICENSE.md
