#!/usr/bin/env bash
# vuln_mapper.sh - simple bash vuln matcher (info-only)
# Usage: ./vuln_mapper.sh vulndb.csv
# Expects CSV with header:
# id,component,min_version,max_version,distro,description,ref
# - component currently supported: kernel
# - distro can be "any" or a substring to match /etc/os-release NAME
#
# Safety: read-only; does NOT exploit anything. Use only on systems you own.
set -euo pipefail

DB="${1:-}"

if [ -z "$DB" ] || [ ! -f "$DB" ]; then
  echo "Usage: $0 vulndb.csv"
  echo "CSV schema: id,component,min_version,max_version,distro,description,ref"
  exit 1
fi

# -------- helpers --------
json_escape() {
  # simple JSON escape for strings
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//
/\\n}"   # newline
  printf "%s" "$s"
}

# normalize version: replace non-digits with dots, collapse repeats, trim dots
normalize_ver() {
  local v="$1"
  v="$(printf '%s' "$v" | sed -E 's/[^0-9]+/./g; s/\.{2,}/./g; s/^\.(.*)/\1/; s/(.*)\.$/\1/')"
  # if empty -> 0
  [ -z "$v" ] && v="0"
  printf "%s" "$v"
}

# compare two versions a and b
# prints: -1 if a < b, 0 if a == b, 1 if a > b
version_cmp() {
  local a="$(normalize_ver "$1")"
  local b="$(normalize_ver "$2")"
  IFS='.' read -ra A <<< "$a"
  IFS='.' read -ra B <<< "$b"
  local la=${#A[@]}
  local lb=${#B[@]}
  local lm=$(( la > lb ? la : lb ))
  local i
  for ((i=0;i<lm;i++)); do
    local va=0 vb=0
    if [ $i -lt $la ]; then va=${A[i]}; fi
    if [ $i -lt $lb ]; then vb=${B[i]}; fi
    # remove leading zeros for numeric compare (avoid octal)
    va=$(printf "%d" "$va" 2>/dev/null || printf "%d" "0")
    vb=$(printf "%d" "$vb" 2>/dev/null || printf "%d" "0")
    if (( va < vb )); then printf "%d" -1; return; fi
    if (( va > vb )); then printf "%d" 1; return; fi
  done
  printf "%d" 0
}

# check if v is in [minv,maxv] inclusive, empty min/max = unbounded
in_range() {
  local v="$1"; local minv="$2"; local maxv="$3"
  if [ -n "$minv" ]; then
    if [ "$(version_cmp "$v" "$minv")" -lt 0 ]; then
      return 1
    fi
  fi
  if [ -n "$maxv" ]; then
    if [ "$(version_cmp "$v" "$maxv")" -gt 0 ]; then
      return 1
    fi
  fi
  return 0
}

# lower-case helper
lc() { printf "%s" "$1" | tr '[:upper:]' '[:lower:]'; }

# read sysinfo
read_sysinfo() {
  local kn archn distname distver
  kn="$(uname -r 2>/dev/null || echo unknown)"
  archn="$(uname -m 2>/dev/null || echo unknown)"
  distname="unknown"; distver="0"
  if [ -f /etc/os-release ]; then
    # shell-parse /etc/os-release safely (only NAME & VERSION_ID)
    # use grep & sed to avoid sourcing unknown content
    distname="$(grep -E '^NAME=' /etc/os-release 2>/dev/null | head -n1 | sed -E 's/NAME=//; s/^"//; s/"$//')"
    distver="$(grep -E '^VERSION_ID=' /etc/os-release 2>/dev/null | head -n1 | sed -E 's/VERSION_ID=//; s/^"//; s/"$//')"
    distname="${distname:-unknown}"
    distver="${distver:-0}"
  fi
  printf "%s|%s|%s|%s" "$kn" "$archn" "$distname" "$distver"
}

# -------- main --------
sysinfo=$(read_sysinfo)
kernel="$(printf "%s" "$sysinfo" | cut -d'|' -f1)"
arch="$(printf "%s" "$sysinfo" | cut -d'|' -f2)"
distro="$(printf "%s" "$sysinfo" | cut -d'|' -f3)"
distro_ver="$(printf "%s" "$sysinfo" | cut -d'|' -f4)"

# Print header JSON
echo "{"
echo "  \"system\": {"
echo "    \"kernel\": \"$(json_escape "$kernel")\","
echo "    \"arch\": \"$(json_escape "$arch")\","
echo "    \"distro\": \"$(json_escape "$distro")\","
echo "    \"distro_version\": \"$(json_escape "$distro_ver")\""
echo "  },"
echo "  \"matches\": ["

first_match=1

# read CSV, skip header
# Simple CSV: no embedded commas in fields. If you need quotes/commas, use a proper parser.
tail -n +2 "$DB" | while IFS=',' read -r id component minv maxv db_distro desc ref; do
  # trim whitespace
  id="${id#"${id%%[![:space:]]*}"}"; id="${id%"${id##*[![:space:]]}"}"
  component="${component#"${component%%[![:space:]]*}"}"; component="${component%"${component##*[![:space:]]}"}"
  minv="${minv#"${minv%%[![:space:]]*}"}"; minv="${minv%"${minv##*[![:space:]]}"}"
  maxv="${maxv#"${maxv%%[![:space:]]*}"}"; maxv="${maxv%"${maxv##*[![:space:]]}"}"
  db_distro="${db_distro#"${db_distro%%[![:space:]]*}"}"; db_distro="${db_distro%"${db_distro##*[![:space:]]}"}"
  desc="${desc#"${desc%%[![:space:]]*}"}"; desc="${desc%"${desc##*[![:space:]]}"}"
  ref="${ref#"${ref%%[![:space:]]*}"}"; ref="${ref%"${ref##*[![:space:]]}"}"

  # only kernel component supported in this simple mapper
  if [ "${component}" != "kernel" ]; then
    continue
  fi

  # check distro match: empty or "any" means match all; otherwise substring match (case-insensitive)
  match_distro=0
  if [ -z "$db_distro" ] || [ "$db_distro" = "any" ]; then
    match_distro=1
  else
    if [ -n "$distro" ]; then
      if [ "$(lc "$distro")" = "$(lc "$db_distro")" ] || [[ "$(lc "$distro")" == *"$(lc "$db_distro")"* ]]; then
        match_distro=1
      fi
    fi
  fi

  if [ "$match_distro" -eq 0 ]; then
    continue
  fi

  # version check: if min or max empty treat as unbounded
  if in_range "$kernel" "$minv" "$maxv"; then
    # output match JSON element
    if [ $first_match -eq 1 ]; then
      first_match=0
    else
      echo "    ,"
    fi
    printf "    { \"id\":\"%s\", \"component\":\"%s\", \"min_version\":\"%s\", \"max_version\":\"%s\", \"distro\":\"%s\", \"description\":\"%s\", \"ref\":\"%s\", \"matched_on\": { \"kernel\":\"%s\", \"distro\":\"%s\" } }" \
      "$(json_escape "$id")" "$(json_escape "$component")" "$(json_escape "$minv")" "$(json_escape "$maxv")" "$(json_escape "$db_distro")" "$(json_escape "$desc")" "$(json_escape "$ref")" "$(json_escape "$kernel")" "$(json_escape "$distro")"
  fi

done

echo ""
echo "  ]"
echo "}"

# end
