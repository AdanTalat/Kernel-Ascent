#!/usr/bin/env python3
"""
Script Name: fetch_debian.py

Query Debian Security Tracker API for vulnerabilities affecting a Debian package and append rows to a CSV file.
Usage examples: python3 fetch_debian.py --package linux --distro debian --out vulndb.csv --component kernel

Notes:
 - This script queries the public JSON security tracker at security-tracker.debian.org.
 - Output CSV rows have fields: id,component,min_version,max_version,distro,description,ref
 - min_version is left empty; max_version corresponds to the fixed version if available.
 - Reference URLs link to the Debian security tracker web page for each CVE.
"""

import argparse
import requests
from pathlib import Path
import csv
import sys

DEBIAN_SECURITY_URL = "https://security-tracker.debian.org/tracker/data/json"
CSV_HEADER = ["id","component","min_version","max_version","distro","description","ref"]

def query_debian_security(package, distro="debian", component="package"):
    try:
        r = requests.get(DEBIAN_SECURITY_URL, timeout=30)
        r.raise_for_status()
        data = r.json()
    except Exception as e:
        print(f"Failed to fetch Debian security data: {e}", file=sys.stderr)
        sys.exit(2)

    rows = []
    for cve_id, cve_data in data.items():
        releases = cve_data.get("releases", {})
        for release, release_data in releases.items():
            if release != distro: continue
            if package in release_data.get("packages", {}):
                pkg_info = release_data["packages"][package]
                fixed_version = pkg_info.get("fixed_version", "")
                description = cve_data.get("description", "").replace("\n", " ")
                ref = f"https://security-tracker.debian.org/tracker/{cve_id}"
                rows.append([cve_id, component, "", fixed_version, distro, description, ref])
                break
    return rows

def append_rows_to_csv(path, rows):
    p = Path(path)
    file_exists = p.exists() and p.stat().st_size > 0
    with p.open("a", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        if not file_exists: writer.writerow(CSV_HEADER)
        for r in rows: writer.writerow(r)

def fetch_debian(args):
    rows = query_debian_security(args.package, distro=args.distro or "debian", component=args.component or "package")
    if not rows:
        print("No Debian vulnerabilities found for that package/distro.")
        sys.exit(0)
    append_rows_to_csv(args.out, rows)
    print(f"Wrote {len(rows)} rows to {args.out}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Fetch Debian Security vulnerabilities")
    parser.add_argument("--package", required=True, help="Debian package name (e.g., linux)")
    parser.add_argument("--distro", default="debian", help="Debian distro codename (default: debian)")
    parser.add_argument("--out", default="vulndb.csv", help="Output CSV file")
    parser.add_argument("--component", default="package", help="Component tag")
    args = parser.parse_args()
    fetch_debian(args)
