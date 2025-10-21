#!/usr/bin/env python3
"""
Filename: fetch_all.py

Combine fetches scripts from `src` directory and store all vulnerabilities into a single CSV file.

Usage: python3 fetch_all.py --out vulndb.csv
"""

from src import fetch_debian, fetch_circl, fetch_osv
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
        rows = fetch_debian.query_debian_security(pkg, distro=deb_args.distro, component=deb_args.component)
        if rows: all_rows.extend(rows)

    # CIRCL fetch: define example CPEs, adjust as needed
    cpe_list = [
        "cpe:2.3:o:linux:linux_kernel:6.0",
        "cpe:2.3:o:linux:linux_kernel:6.1",
        "cpe:2.3:o:linux:linux_kernel:6.2",
        "cpe:2.3:o:linux:linux_kernel:6.3",
        "cpe:2.3:a:sudo:sudo:1.8",
        "cpe:2.3:a:sudo:sudo:1.9",
    ]
    # CIRCL fetch returns rows from query_circl()
    for cpe in cpe_list:
        data = fetch_circl.query_circl(cpe)
        if not data: continue
        if isinstance(data, list):
            for item in data:
                cid, desc, ref0 = fetch_circl.normalize_cve_item(item)
                if cid:
                    all_rows.append([cid, "kernel", "", "", "any", desc.replace("\n"," "), ref0])
        elif isinstance(data, dict):
            for k, v in data.items():
                if isinstance(v, list):
                    for item in v:
                        cid, desc, ref0 = fetch_circl.normalize_cve_item(item)
                        if cid:
                            all_rows.append([cid, "kernel", "", "", "any", desc.replace("\n"," "), ref0])

    # OSV fetch: example queries
    osv_queries = [
        {"ecosystem": "Debian", "package": "linux", "version": "6.2.0", "component": "kernel", "distro": "debian"},
        {"ecosystem": "Debian", "package": "sudo", "version": "1.9.5", "component": "package", "distro": "debian"},
        {"ecosystem": "PyPI", "package": "openssl", "version": "3.0.7", "component": "package", "distro": "any"},
    ]
    for q in osv_queries:
        resp = fetch_osv.query_osv(q["ecosystem"], q["package"], q["version"])
        if not resp: continue
        vulns = resp.get("vulns") or resp.get("vulnerabilities") or resp.get("results") or []
        for v in vulns:
            try:
                row = fetch_osv.vuln_to_row(v, q.get("component", "package"), q.get("distro", "any"))
                all_rows.append(row)
            except Exception: continue

    if not all_rows:
        print("No vulnerabilities found from any source.")
        sys.exit(0)

    append_rows_to_csv(args.output, all_rows)
    print(f"Wrote {len(all_rows)} rows to {args.output}")

if __name__ == "__main__":
    main()
