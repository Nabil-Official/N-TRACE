# N-TRACE

**Network Trace & IP Intelligence Toolkit — Bash + Python, built for Termux and Linux.**

Author: **Nabil Rahman**
GitHub: [github.com/Nabil-Official](https://github.com/Nabil-Official)

![version](https://img.shields.io/badge/version-v1.0.0-6366f1)
![python](https://img.shields.io/badge/python-3.9%2B-2dd4bf)
![license](https://img.shields.io/badge/license-MIT-white)

---

## Overview

N-TRACE is a terminal-based toolkit for IP lookups and quick network-related utilities. It runs on Termux (Android) and any Linux system with Python 3.

## Features

| # | Module | Description |
|---|--------|-------------|
| 1 | **IP-TRACER** | Geolocation & ISP lookup for a public IP address |
| 2 | **IP-PHISH** | capture the Target's IP Address) |
| 3 | **RANDOM-IP-GENERATOR** | Generates up to 50 random, syntactically valid public IPv4 addresses |
| 4 | **UPDATE** | Pulls the latest version if installed via Git |
| 5 | **EXIT** | Clean exit |

## Requirements

- Python 3.9+
- Bash
- Git (for install/update)
- Internet connection for IP lookup

No third-party Python packages are required — N-TRACE uses only the Python standard library.

## Install

```bash
git clone https://github.com/Nabil-Official/N-TRACE.git
cd N-TRACE
chmod +x ntrace.sh
./ntrace.sh
```

### On Termux

```bash
pkg update -y
pkg install python git -y
```

### On Debian/Ubuntu

```bash
sudo apt-get update
sudo apt-get install -y python3 git
```

## Usage

Run `./ntrace.sh`, then pick an option from the main menu using its number:

- **1 — IP-TRACER:** Enter a public IP (or leave blank to check your own) to see geolocation and ISP info.
- **3 — RANDOM-IP-GENERATOR:** Enter how many random IPv4 addresses to generate (max 50).
- **4 — UPDATE:** Pulls the latest changes if N-TRACE was installed via `git clone`.
- **5 — EXIT:** Closes the program.

## Screenshots

<p align="center">
  <img src="assets/ss1.png" alt="N-TRACE main menu" width="80%">
</p>

## Update

If installed with Git:

```bash
git pull
```

## Disclaimer

IP geolocation is approximate and can be affected by VPNs, mobile carriers, and proxies. A generated random IP is illustrative only and does not mean that address is assigned or belongs to any particular person or device. Use responsibly and only on systems/targets you have explicit permission to test.

## License

This project is licensed under the [MIT License](LICENSE).

## Contributing

Pull requests are welcome. For major changes, please open an issue first to discuss what you'd like to change.

## Author

**Nabil Rahman**
GitHub: [@Nabil-Official](https://github.com/Nabil-Official)
