#!/bin/bash
# Author: TheLeopard65
#
# Script Title: Bash Array Creator for Kernel Versions
# Description: Filters CVEs from the last 3 years (based on CVE year) from a Kernel-version CVE list and outputs a Bash array like "CVE-ID:kernel-version".
#
# Example usage: ./kernel-BAC.sh KERNEL_VERSIONS_CVE ../database/Kernel-CVEs-List.json ../database/Kernel-CVEs-L3Y.sh
# Output example: declare -a KERNEL_VERSIONS_CVE=( "CVE-2025-32463:6.8.12" "CVE-2024-11812:6.6.5" )
#
# ------------------------------------------------------------------------------

show_help() {
    echo "Usage: $0 <variable-name> [<input-json>] [<output-sh>]"
    echo
    echo "Filters CVEs from the last 3 years from a Kernel version to CVE mapping, and converts the filtered result into a single Bash array of the form 'CVE-ID:kernel-version'."
    echo
    echo "Arguments:"
    echo "  variable-name   Name of the Bash array variable to create (e.g., KERNEL_VERSIONS_CVE)"
    echo "  input-json      Path to the input JSON file (default: ../database/Kernel-CVEs-List.json)"
    echo "  output-sh       Path to the output Bash file (default: ../database/Kernel-CVEs-L3Y.sh)"
    echo
    echo "Example: $0 KERNEL_VERSIONS_CVE ../database/Kernel-CVEs-List.json ../database/Kernel-CVEs-L3Y.sh"
    echo
    echo "Tips:"
    echo "  - Run 'jq --version' to ensure jq is installed."
    echo "  - The generated file can be sourced with: source <output-sh>"
    echo
    exit 0
}

if [[ "$1" == "-h" || "$1" == "--help" || $# -lt 1 ]]; then show_help; fi

VAR_NAME="${1:-KERNEL_VERSIONS_CVE}"
INPUT="${2:-../database/Kernel-CVEs-List.json}"
OUTPUT="${3:-../database/Kernel-CVEs-L3Y.sh}"
THRESHOLD_YEAR=$(( $(date +%Y) - 3 ))

if ! command -v jq >/dev/null 2>&1; then
    echo "[!] Error: 'jq' is not installed. Please install it using: sudo apt install jq"
    exit 1
fi

if [[ ! -f "$INPUT" ]]; then
    echo "[!] Error: Input file not found: $INPUT"
    exit 1
fi

echo "[#] Filtering Linux Kernel CVEs for the years $THRESHOLD_YEAR and afterwards."

jq -r --arg var "$VAR_NAME" --argjson year "$THRESHOLD_YEAR" '
  [
    to_entries[] |
    {ver: .key, cves: (.value | to_entries[] | .value[])}
  ]
  | map(select(
      (.cves | split("-")[1]? | tonumber? // 0) >= $year
    ))
  | [ .[] | "\"" + .cves + ":" + .ver + "\"" ]
  | "declare -a " + $var + "=(" + (join(" ")) + ")"
' "$INPUT" > "$OUTPUT"

echo "[#] Saved filtered and array-formatted Kernel CVE mappings to: $OUTPUT"
