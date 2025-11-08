#!/bin/bash
# Author: TheLeopard65
#
# Kernel Version Mapper: Filters Kernel CVE to version mappings to only include
#                        entries from the last 3 years (based on current year).
#
# Example usage: ./version-mapper-kernel.sh ../database/Kernel-CVEs-List.json ../database/Kernel-CVEs-List-L3Y.json
#
# Example behavior:
#   Input JSON structure (Kernel-CVEs-List.json):
#     {
#       "CVE-2025-32463": {
#         "kernel": ["5.18.0", "5.19.0", "6.0.0"],
#         "debian": ["5.10.0-13", "6.1.0-2"]
#       },
#       "CVE-2020-27675": {
#         "kernel": ["5.4.0"],
#         "debian": ["4.19.0-17"]
#       }
#     }
#
#   Output JSON (Kernel-CVEs-List-L3Y.json):
#     {
#       "CVE-2025-32463": {
#         "kernel": ["5.18.0", "5.19.0", "6.0.0"],
#         "debian": ["5.10.0-13", "6.1.0-2"]
#       }
#     }
#
# Description:
#   - This script filters the CVE list to only include CVEs whose *year component*
#     (e.g., “2025” in “CVE-2025-32463”) falls within the last 3 years.
#   - Automatically calculates the current year and removes older entries.
#
# Requirements: jq (https://stedolan.github.io/jq/)
#
# Example threshold behavior: If the current year is 2025, the script keeps CVEs from 2023, 2024, and 2025.
#
# ------------------------------------------------------------------------------

show_help() {
    echo "Usage: $0 [<input-json>] [<output-json>]"
    echo
    echo "Filters Kernel CVE mappings to include only CVEs from the last 3 years."
    echo
    echo "Arguments:"
    echo "  input-json   Path to the input JSON file (default: ../database/Kernel-CVEs-List.json)"
    echo "  output-json  Path to the output JSON file (default: ../database/Kernel-CVEs-List-L3Y.json)"
    echo
    echo "Example:"
    echo "  $0 ../database/Kernel-CVEs-List.json ../database/Kernel-CVEs-List-L3Y.json"
    echo
    echo "Details:"
    echo "  - Automatically calculates the last-3-years threshold."
    echo "  - Keeps only CVEs where the year part (e.g., 2024 in CVE-2024-XXXX) >= threshold."
    echo "  - Requires jq to be installed."
    echo
    echo "Tips:"
    echo "  - Verify jq is installed with: jq --version"
    echo "  - Use this script before creating a compact Bash array of CVEs (see bash-array-creator.sh)."
    echo
    exit 0
}

# ------------------------------------------------------------------------------

if [[ $# -eq 0 || "$1" == "-h" || "$1" == "--help" ]]; then
    show_help
fi

INPUT="$1"
OUTPUT="$2"
THRESHOLD_YEAR=$(( $(date +%Y) - 3 ))

if ! command -v jq >/dev/null 2>&1; then
    echo "[!] Error: 'jq' is not installed. Please install it using: sudo apt install jq"
    exit 1
fi

if [[ ! -f "$INPUT" ]]; then
    echo "[!] Error: Input file not found: $INPUT"
    echo "    Run with --help for usage information."
    exit 1
fi

echo "[#] Filtering Linux Kernel CVE-IDs for years >= $THRESHOLD_YEAR ..."
jq -c --argjson year "$THRESHOLD_YEAR" '
  to_entries
  | map(
      { key: .key,
        value:
          (.value
           | to_entries
           | map(
               { key: .key,
                 value:
                   ( .value
                     | map(select(
                         (split("-")[1] | tonumber) >= $year
                       ))
                   )
               }
             )
           | from_entries
          )
      }
    )
  | from_entries
' "$INPUT" > "$OUTPUT"

echo "[#] Saved filtered Linux Kernel CVE-ID mappings to: $OUTPUT"
