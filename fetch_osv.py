#!/usr/bin/env python3
"""
fetch_osv.py

Query OSV.dev for vulnerabilities affecting a package/version and append rows to a CSV
compatible with vuln_mapper.

Usage examples:
  pip install requests
  python3 fetch_osv.py --ecosystem "Debian" --package "linux" --version "6.12.38+kali-amd64" --out vulndb.csv --distro "Kali GNU/Linux" --kernel

Notes:
 - This script is info-only. It creates CSV rows with fields:
   id,component,min_version,max_version,distro,description,ref
 - OSV responses are best-effort mapped to min/max version ranges (if available).
"""
import argparse
import csv
import json
import sys
import requests
from pathlib import Path

OSV_URL = "https://api.osv.dev/v1/query"
CSV_HEADER = ["id","component","min_version","max_version","distro","description","ref"]

def query_osv(ecosystem, package, version):
    payload = {
        "package": {"ecosystem": ecosystem, "name": package},
        "version": version
    }
    r = requests.post(OSV_URL, json=payload, timeout=30)
    r.raise_for_status()
    return r.json()

def extract_range_from_affected(affected):
    # Best-effort: look at first affected entry, then at ranges.events for introduced/fixed
    minv = ""
    maxv = ""
    if not affected:
        return minv, maxv
    a = affected[0]
    ranges = a.get("ranges", []) or []
    for rng in ranges:
        # many ecosystems use 'events' with introduced/fixed
        events = rng.get("events", []) or []
        for ev in events:
            if "introduced" in ev and not minv:
                minv = ev.get("introduced","")
            if "fixed" in ev and not maxv:
                # OSV records 'fixed' meaning versions >= fixed are not affected, so we treat max = fixed (exclusive)
                maxv = ev.get("fixed","")
    return minv, maxv

def vuln_to_row(vuln, component_tag, distro_label):
    vid = vuln.get("id","")
    desc = vuln.get("summary") or vuln.get("details") or ""
    refs = vuln.get("references", []) or []
    ref0 = refs[0]["url"] if refs and isinstance(refs[0], dict) and "url" in refs[0] else (refs[0] if refs else "")
    minv, maxv = extract_range_from_affected(vuln.get("affected", []))
    return [vid, component_tag, minv, maxv, distro_label or "any", desc.replace("\n"," "), ref0]

def append_rows_to_csv(path, rows):
    p = Path(path)
    file_exists = p.exists() and p.stat().st_size > 0
    with p.open("a", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        if not file_exists:
            writer.writerow(CSV_HEADER)
        for r in rows:
            writer.writerow(r)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--ecosystem", required=True, help="OSV ecosystem (e.g., 'Debian','Ubuntu','PyPI')")
    parser.add_argument("--package", required=True, help="Package name as known to OSV (e.g., 'linux')")
    parser.add_argument("--version", required=True, help="Installed version string to query")
    parser.add_argument("--out", default="vulndb.csv", help="Output CSV file to append")
    parser.add_argument("--distro", default="", help="Optional distro label for CSV 'distro' column")
    parser.add_argument("--kernel", action="store_true", help="Set component='kernel' instead of 'package'")
    args = parser.parse_args()

    try:
        resp = query_osv(args.ecosystem, args.package, args.version)
    except Exception as e:
        print("OSV query failed:", e, file=sys.stderr)
        sys.exit(2)

    # OSV returns items in "vulns" (or "vulnerabilities") depending on response; handle both.
    vulns = resp.get("vulns") or resp.get("vulnerabilities") or resp.get("results") or []
    if not vulns:
        # sometimes OSV returns top-level vuln objects in 'vulnerabilities'
        if isinstance(resp, dict) and any(k.startswith("CVE-") for k in resp.keys()):
            print("No structured vulns found in OSV response.", file=sys.stderr)
            sys.exit(0)

    rows = []
    for v in vulns:
        try:
            rows.append(vuln_to_row(v, "kernel" if args.kernel else "package", args.distro))
        except Exception:
            continue

    if not rows:
        print("No vulnerabilities returned for that package/version (no rows to append).")
        sys.exit(0)

    append_rows_to_csv(args.out, rows)
    print(f"Wrote {len(rows)} row(s) to {args.out}")

if __name__ == "__main__":
    main()
