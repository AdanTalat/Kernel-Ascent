#!/usr/bin/env python3
"""
vuln_mapper.py
Reads vulndb.csv (CSV with quotes/commas handled correctly), gathers local system info,
matches 'kernel' rows by version range and distro substring, and prints valid JSON.

Usage:
  python3 vuln_mapper.py vulndb.csv | jq .

Requirements: Python 3.8+. Optional: pip install packaging (for robust version compare).
"""
import csv, json, sys, subprocess, pathlib
from packaging.version import Version, InvalidVersion

def read_sysinfo():
    # kernel
    try:
        kern = subprocess.check_output(["uname", "-r"], text=True).strip()
        arch = subprocess.check_output(["uname", "-m"], text=True).strip()
    except Exception:
        kern = "unknown"; arch = "unknown"
    # distro
    distro = "unknown"; distro_ver = "0"
    try:
        with open("/etc/os-release","r",encoding="utf-8") as f:
            for line in f:
                if line.startswith("NAME="):
                    distro = line.split("=",1)[1].strip().strip('"')
                elif line.startswith("VERSION_ID="):
                    distro_ver = line.split("=",1)[1].strip().strip('"')
    except Exception:
        pass
    return {"kernel": kern, "arch": arch, "distro": distro, "distro_version": distro_ver}

def normalize_kernel_version(k):
    # strip distribution suffix commonly present like "6.12.38+kali-amd64" -> "6.12.38"
    # keep the part that looks like semver at start
    import re
    m = re.match(r"(\d+(?:\.\d+){0,3})", k)
    return m.group(1) if m else k

def version_cmp(a, b):
    # returns -1 if a<b, 0 if equal, 1 if a>b
    try:
        va = Version(a)
        vb = Version(b)
    except InvalidVersion:
        # fallback: compare numeric prefix
        return (a > b) - (a < b)
    if va < vb: return -1
    if va > vb: return 1
    return 0

def in_range(v, minv, maxv):
    # empty min/max means unbounded
    if minv:
        if version_cmp(v, minv) < 0: return False
    if maxv:
        # OSV 'fixed' may mean vulnerability affects versions < fixed.
        # We treat maxv as inclusive upper bound for simplicity; adjust if needed.
        if version_cmp(v, maxv) > 0: return False
    return True

def read_csv_rows(path):
    rows = []
    with open(path, newline='', encoding='utf-8') as csvfile:
        reader = csv.DictReader(csvfile)
        for r in reader:
            # normalize keys to expected names (robust to minor header differences)
            row = {
                "id": r.get("id","").strip(),
                "component": r.get("component", r.get("component","")).strip(),
                "min_version": r.get("min_version", r.get("min","")).strip(),
                "max_version": r.get("max_version", r.get("max","")).strip(),
                "distro": r.get("distro","").strip(),
                "description": r.get("description", "").strip(),
                "ref": r.get("ref", r.get("reference","")).strip()
            }
            rows.append(row)
    return rows

def main():
    if len(sys.argv) < 2:
        print("Usage: python3 vuln_mapper.py vulndb.csv", file=sys.stderr)
        sys.exit(1)
    dbpath = pathlib.Path(sys.argv[1])
    if not dbpath.exists():
        print("CSV file not found:", dbpath, file=sys.stderr); sys.exit(1)

    sysinfo = read_sysinfo()
    kver_raw = sysinfo["kernel"]
    kver = normalize_kernel_version(kver_raw)

    rows = read_csv_rows(dbpath)
    matches = []
    for r in rows:
        if (r["component"] or "").lower() != "kernel":
            continue
        db_distro = (r["distro"] or "").strip()
        # distro match: empty or 'any' -> match; otherwise case-insensitive substring
        distro_ok = False
        if not db_distro or db_distro.lower() == "any":
            distro_ok = True
        else:
            if sysinfo["distro"] and db_distro.lower() in sysinfo["distro"].lower():
                distro_ok = True
        if not distro_ok:
            continue

        minv = r["min_version"] or ""
        maxv = r["max_version"] or ""
        # normalize min/max similar to sys kernel
        if minv: minv = normalize_kernel_version(minv)
        if maxv: maxv = normalize_kernel_version(maxv)

        # compare using packaging.Version when possible
        try:
            if in_range(Version(kver).public, minv, maxv) if minv or maxv else True:
                matches.append({**r, "matched_on": {"kernel": kver_raw, "distro": sysinfo["distro"]}})
                continue
        except Exception:
            # fallback to string/numeric compare
            if in_range(kver, minv, maxv):
                matches.append({**r, "matched_on": {"kernel": kver_raw, "distro": sysinfo["distro"]}})

    output = {"system": sysinfo, "matches": matches}
    print(json.dumps(output, indent=2, ensure_ascii=False))

if __name__ == "__main__":
    main()
