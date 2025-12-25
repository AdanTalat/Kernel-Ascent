#!/usr/bin/env python3
"""
Script Name: generate-db.py

Combine fetches scripts from the `fetchers` directory and store all vulnerabilities into a single CSV file.
Usage: python3 generate-db.py --output vulndb.csv
"""

from fetchers import fetch_debian_db, fetch_circl_db, fetch_osv_db
from pathlib import Path
import argparse
import sys
import csv

CSV_HEADER = ["id","component","min_version","max_version","distro","description","ref"]

def append_rows_to_csv(path, rows):
    p = Path(path)
    file_exists = p.exists() and p.stat().st_size > 0
    with p.open("a", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        if not file_exists: writer.writerow(CSV_HEADER)
        for r in rows: writer.writerow(r)

def main():
    parser = argparse.ArgumentParser(description="Fetch vulnerabilities from Debian, CIRCL, and OSV")
    parser.add_argument("--output", "-o", required=True, help="Specify the Output CSV file for storing the vulnerability Information")
    args = parser.parse_args()
    class DebianArgs:
        package = None
        distro = "debian"
        output = args.output
        component = "package"

    debian_packages = ["linux", "sudo", "bash", "openssl", "glibc"]
    all_rows = []

    for pkg in debian_packages:
        deb_args = DebianArgs()
        deb_args.package = pkg
        rows = fetch_debian_db.query_debian_security(pkg, distro=deb_args.distro, component=deb_args.component)
        if rows: all_rows.extend(rows)

    cpe_list = [
        # Kernel versions (6.0 to 6.12, covering last 24 months)
        "cpe:2.3:o:linux:linux_kernel:6.0", "cpe:2.3:o:linux:linux_kernel:6.1", "cpe:2.3:o:linux:linux_kernel:6.2",
        "cpe:2.3:o:linux:linux_kernel:6.3", "cpe:2.3:o:linux:linux_kernel:6.4", "cpe:2.3:o:linux:linux_kernel:6.5",
        "cpe:2.3:o:linux:linux_kernel:6.6", "cpe:2.3:o:linux:linux_kernel:6.7", "cpe:2.3:o:linux:linux_kernel:6.8",
        "cpe:2.3:o:linux:linux_kernel:6.9", "cpe:2.3:o:linux:linux_kernel:6.10", "cpe:2.3:o:linux:linux_kernel:6.11",
        "cpe:2.3:o:linux:linux_kernel:6.12",
        # Sudo versions (recent, last ~24 months)
        "cpe:2.3:a:sudo:sudo:1.9.13", "cpe:2.3:a:sudo:sudo:1.9.14", "cpe:2.3:a:sudo:sudo:1.9.15",
    ]
    for cpe in cpe_list:
        data = fetch_circl_db.query_circl(cpe)
        if not data: continue
        if isinstance(data, list):
            for item in data:
                cid, desc, ref0 = fetch_circl_db.normalize_cve_item(item)
                if cid: all_rows.append([cid, "kernel" if "linux_kernel" in cpe else "package", "", "", "any", desc.replace("\n"," "), ref0])
        elif isinstance(data, dict):
            for k, v in data.items():
                if isinstance(v, list):
                    for item in v:
                        cid, desc, ref0 = fetch_circl_db.normalize_cve_item(item)
                        if cid: all_rows.append([cid, "kernel" if "linux_kernel" in cpe else "package", "", "", "any", desc.replace("\n"," "), ref0])

    osv_queries = [
        {"ecosystem": "Debian", "package": "linux", "version": "6.12.38", "component": "kernel", "distro": "debian"},
        {"ecosystem": "Debian", "package": "sudo", "version": "1.9.15", "component": "package", "distro": "debian"},
        {"ecosystem": "PyPI", "package": "openssl", "version": "3.0.7", "component": "package", "distro": "any"},
    ]
    for q in osv_queries:
        resp = fetch_osv_db.query_osv(q["ecosystem"], q["package"], q["version"])
        if not resp: continue
        vulns = resp.get("vulns") or resp.get("vulnerabilities") or resp.get("results") or []
        for v in vulns:
            try:
                row = fetch_osv_db.vuln_to_row(v, q.get("component", "package"), q.get("distro", "any"))
                all_rows.append(row)
            except Exception: continue

    if not all_rows:
        print("No vulnerabilities found from any source.")
        sys.exit(0)

    append_rows_to_csv(args.output, all_rows)
    print(f"Wrote {len(all_rows)} rows to {args.output}")

if __name__ == "__main__": main()
