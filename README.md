# Kernel Ascent
> **Ascend to Root, Descend to Boot - an automated system reconnaissance and vulnerability mapping framework.**

**Kernel Ascent** is a hybrid system reconnaissance and vulnerability intelligence toolkit. It combines **local privilege escalation enumeration** (via `recon.sh`) with **vulnerability data aggregation** from multiple public sources (via `generate.py` and the `src` fetchers).

This project is designed for:
- Security researchers and penetration testers performing post-exploitation or kernel analysis.
- System administrators auditing privilege boundaries.
- Developers studying CVE aggregation from Debian, CIRCL, and OSV sources.

---

## Repository Structure

```
Kernel-Ascent/
|-- recon.sh                # System reconnaissance and privilege escalation enumeration script
|-- generate.py             # Python vulnerability Database fetch aggregator (Debian, CIRCL, OSV)
|-- vuln_mapper.py          # (Legacy) Vulnerability mapping utilities
|-- vuln_mapper.sh          # Shell wrapper for vulnerability mapping
|-- database/               # Local database or cached vulnerability data storage
|-- src/                    # Vulnerablity Database fetchers (fetch_debian, fetch_circl, fetch_osv)
\-- requirements.txt        # Requirements file for the Python dependencies
```

---

## eatures

### System Reconnaissance (`recon.sh`)
A comprehensive enumeration utility that performs:
- **Basic host profiling** (user, hostname, kernel, distro, sudo, uptime, memory, disk)
- **Privilege assessment**
  - SUID / SGID binaries
  - File capabilities
  - Writable and readable sensitive files
  - Abnormal ownership in system paths
- **Regex-driven secret discovery**
  - SSH keys, AWS credentials, tokens, `.env` files, database dumps, etc.
- **Color-coded risk severity**
  - `RED` - exploitable or sensitive data
  - `YELLOW` - suspicious / noteworthy info
  - `PURPLE` - user, host, or environment identifiers  
  - `GREEN` - safe or benign info
  - `RED_ON_YELLOW` - critical vectors (kernel version, sudo, UID 0)

#### Example Run:
```bash
chmod +x recon.sh
./recon.sh
```

---

### Vulnerability Aggregation (`generate.py`)

This Python module unifies vulnerability information from:

* **Debian Security Tracker**
* **CIRCL CVE Search**
* **OSV.dev API**

It outputs a consolidated CSV file for further mapping or cross-referencing with local system data.

#### Usage:

```bash
python3 generate.py --output vulndb.csv
```

#### Data Sources Queried:

* Debian packages: `linux`, `sudo`, `bash`, `openssl`, `glibc`
* CIRCL CPEs for Linux kernel and sudo
* OSV queries across `Debian` and `PyPI`

---

## Installation

### Requirements

Kernel Ascent requires **Python => 3.8** and **bash => 5.0**.

Install Python dependencies:

```bash
pip install -r requirements.txt
```

---

## Typical Workflow

1. **Enumerate the target system**

   ```bash
   ./recon.sh
   ```

   → Generates a detailed privilege & environment audit.

2. **Aggregate vulnerability data**

   ```bash
   python3 generate.py -o vulndb.csv
   ```

   → Fetches and merges CVEs from Debian, CIRCL, and OSV.

3. *(Optional)* **Correlate results** using `vuln_mapper.py` or your own mapping logic.

---

## Integration Ideas

* Combine `recon.sh` output with vulnerability CSVs to build a **context-aware privilege escalation matrix**.
* Use `database/` as a cache or offline mirror for CVE references.
* Integrate into automated post-exploitation frameworks or security pipelines.

---

## Disclaimer

Use responsibly. You are responsible for your own actions.
> **Kernel Ascent** is intended for authorized security auditing, research, and educational use only.
> Misuse of this tool on systems without permission may violate applicable laws.

---

## License

This project is licensed under the terms of the **MIT License**.
See the [`LICENSE`](./LICENSE) file for details.

---

## Project Authors

- [Yasir Mehmood](https://github.com/Theleopard65)
- [Adan Talat](https://github.com/adantalat)

---
