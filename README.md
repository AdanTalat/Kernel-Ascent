# Kernel Ascent

> **Ascend to Root, Descend to Boot — automated system reconnaissance & vulnerability mapping.**

Kernel Ascent is a hybrid reconnaissance + vulnerability intelligence toolkit for Linux. It automates local privilege-escalation (LPE) enumeration and aggregates public vulnerability feeds so you can quickly find which CVEs actually apply to a host. Intended for lab use, audits, and research.

---

## Repo layout

```
Kernel-Ascent/
├─ src/                    # fetchers: fetch_circl.py, fetch_debian.py, fetch_osv.py
├─ .gitignore
├─ LICENSE
├─ generate.py             # aggregator that imports src fetchers and builds vulndb.csv
├─ recon.sh                # victim-side enumeration + mapping orchestrator
├─ requirements.txt        # Python deps (requests, packaging)
└─ README.md

```

## Features

### System Recon (recon.sh)

* Host profile: kernel, distro, hostname, uptime, memory, disk.
* Privilege checks: SUID/SGID, file capabilities, sudoers scan.
* Permission checks: world-writable files/dirs, odd ownership.
* Lightweight secret discovery (regex-driven, configurable).
* Output: artifacts in `reports/` and a short JSON summary.

**Run:**

```bash
chmod +x recon.sh
./recon.sh ./reports/vulndb.csv ./reports/result.json
```

---

### Vulnerability Aggregation (generate.py)

* Sources: Debian Security Tracker wrappers, CIRCL (`cve.circl.lu`), OSV.dev API.
* Outputs canonical CSV rows:
  `id,component,min_version,max_version,distro,description,ref`
* Designed to be extended with new packages/CPEs and deduplication later.

**Run:**

```bash
python3 generate.py --output vulndb.csv
```

---

### Matching & Reporting (vuln_mapper.py)

* Robust CSV parsing (handles quoted fields & commas).
* Normalizes kernel version strings and compares semver-like ranges.
* Outputs clean JSON suitable for `jq` or a Python reporter.

**Run:**

```bash
python3 vuln_mapper.py vulndb.csv | jq .
```

---

## Typical workflow

1. Snapshot the VM you will test (always).
2. Update the vulnerability DB:

   ```bash
   python3 generate.py -o database/vulndb.csv
   ```
3. Run reconnaissance & mapping:

   ```bash
   ./recon.sh database/vulndb.csv reports/result.json
   ```
4. Review `reports/result.json` or run `jq` to inspect matches and follow `ref` links for details.

---

## Installation

Requires Python 3.8+ and bash 5+. Prefer a virtualenv for Python:

```bash
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
```

---

## Safety & responsible use

* **Only** run this toolkit on systems you own or where you have explicit written permission.
* The project is **info-only** by default — fetchers collect CVE metadata; no exploits are run.
* If/when exploit modules are added, they will be gated behind explicit confirmations and snapshot checks.

---

## Extending & integration ideas

* Add severity/exploit-availability tags to `generate.py` output and prioritize LPE-related CVEs.
* Create a `reporter.py` to render a human-friendly HTML/PDF executive summary.
* Integrate with CI (weekly DB refresh) or a SIEM (send diffs of new matches as alerts).

---

## Contributing

Contributions, bug reports, and feature requests welcome. Please:

1. Fork the repo.
2. Add tests or documentation for new fetchers.
3. Open a PR with a clear description and safety notes.

---

## License

MIT — see [LICENSE](./LICENSE).

---

## Authors

* Yasir Mehmood — [https://github.com/Theleopard65](https://github.com/Theleopard65)
* Adan Talat — [https://github.com/adantalat](https://github.com/adantalat)

---

If you’d like, I can:

* produce a short `USAGE.md` with copy-paste example runs, or
* add a ready-to-use GitHub Actions workflow to run `generate.py` weekly and commit the updated `vulndb.csv` to a branch (safe only for non-sensitive public data). Which would you prefer?
