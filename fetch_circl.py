#!/usr/bin/env python3
"""
fetch_circl.py

Query CIRCL cve.circl.lu API for CVEs matching a CPE or vendor/product string and append to CSV.

Usage examples:
  pip install requests
  python3 fetch_circl.py --cpe "cpe:2.3:o:linux:kernel:6.12" --out vulndb.csv --distro "Kali GNU/Linux"

Notes:
 - This is best-effort: CIRCL endpoints sometimes return different JSON shapes; script attempts to extract id, summary, references.
 - Output CSV rows: id,component,min_version,max_version,distro,description,ref
"""
import argparse
import csv
import sys
import requests
from pathlib import Path

BASE = "https://cve.circl.lu/api/cvefor/"  # endpoint: /api/cvefor/<cpe>

CSV_HEADER = ["id","component","min_version","max_version","distro","description","ref"]

def query_circl(cpe):
    url = BASE + cpe
    r = requests.get(url, timeout=30)
    r.raise_for_status()
    return r.json()

def normalize_cve_item(item):
    # item is expected to be a dict describing a CVE. Try multiple possible fields.
    cid = item.get("id") or item.get("Name") or item.get("CVE") or item.get("cve") or item.get("ID") or ""
    desc = item.get("summary") or item.get("cvss") or item.get("summary") or ""
    refs = item.get("references") or item.get("Reference") or []
    ref0 = refs[0] if refs else ""
    return cid, desc, ref0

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
    parser.add_argument("--cpe", required=True, help="CPE 2.3 string or product identifier (used in CIRCL endpoint)")
    parser.add_argument("--out", default="vulndb.csv", help="Output CSV file")
    parser.add_argument("--distro", default="any", help="Optional distro label")
    parser.add_argument("--component", default="kernel", help="Component tag (kernel/package)")
    args = parser.parse_args()

    try:
        data = query_circl(args.cpe)
    except Exception as e:
        print("CIRCL query failed:", e, file=sys.stderr)
        sys.exit(2)

    if not data:
        print("No data returned for CPE", args.cpe)
        sys.exit(0)

    rows = []
    # CIRCL /api/cvefor returns a list of CVE objects; iterate
    if isinstance(data, list):
        for item in data:
            cid, desc, ref0 = normalize_cve_item(item)
            if not cid:
                continue
            # CIRCL does not provide neat version ranges in this endpoint; leave min/max empty
            rows.append([cid, args.component, "", "", args.distro, (desc or "").replace("\n"," "), ref0])
    elif isinstance(data, dict):
        # try to extract CVEs from dict structure
        # e.g., look for 'result' or list values
        for k, v in data.items():
            if isinstance(v, list):
                for item in v:
                    cid, desc, ref0 = normalize_cve_item(item)
                    if cid:
                        rows.append([cid, args.component, "", "", args.distro, (desc or "").replace("\n"," "), ref0])
    else:
        print("Unknown CIRCL response format", file=sys.stderr)
        sys.exit(0)

    if not rows:
        print("No CVE rows extracted from CIRCL response.")
        sys.exit(0)

    append_rows_to_csv(args.out, rows)
    print(f"Wrote {len(rows)} rows to {args.out}")

if __name__ == "__main__":
    main()
