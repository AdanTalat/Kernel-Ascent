#!/bin/bash
# Author: TheLeopard65
#
# Script Title: Bash Array Creator for Sudo Versions
# Description: Converts a JSON CVE to version list mapping into a single Bash array. Each entry is stored as "CVE-ID:version" inside a single array.
#
# Example usage: ./sudo-BAC.sh SUDO_VERSIONS_CVE ../database/Sudo-CVE-ID-List.json ../database/Sudo-CVE-Bash-Arrays.sh
# Example output: declare -a SUDO_CVE_VERSION_MAP=( "CVE-2025-32463:1.9.14" "CVE-2025-32463:1.9.14p1" "CVE-2025-32462:1.8.8" )
# Extra Tips: The generated Bash file can then be sourced in other scripts: source ../database/Sudo-CVE-Bash-Arrays.sh
#

show_help() {
    echo "Usage: $0 <variable-name> <input-json> <output-sh>"
    echo
    echo "Converts a JSON mapping of CVE IDs to version lists into a single Bash array."
    echo
    echo "Arguments:"
    echo "  variable-name   Name of the Bash array variable to create (e.g., SUDO_CVE_VERSION_MAP)"
    echo "  input-json      Path to the input JSON file containing the CVE→versions mapping"
    echo "  output-sh       Path to the output .sh file where the Bash array will be written"
    echo
    echo "Example:$0 SUDO_VERSIONS_CVE ../database/Sudo-CVE-ID-List.json ../database/Sudo-CVE-Bash-Arrays.sh"
    echo
    echo "Tips:"
    echo "  - Run 'jq --version' to ensure jq is installed."
    echo "  - The generated file can be sourced with: source <output-sh>"
    echo
    exit 0
}

if [[ $# -eq 0 || "$1" == "-h" || "$1" == "--help" || $# -lt 3 ]]; then
	show_help
fi

VAR_NAME="${1:-SUDO_KERNEL_CVE}"
INPUT="${2:-../database/Sudo-CVE-ID-List.json}"
OUTPUT="${3:-../database/sudo-Bash-Array.sh}"

if [[ ! -f "$INPUT" ]]; then
    echo "[!] Error: Input file not found: $INPUT"
    exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
    echo "[!] Error: 'jq' is not installed. Please install it using: sudo apt install jq"
    exit 1
fi

jq -r --arg var "$VAR_NAME" '
  to_entries
  | [ .[] | {key: .key, versions: .value[]} ]
  | "declare -a " + $var + "=(" +
    (map("\"" + .key + ":" + .versions + "\"") | join(" ")) +
    ")"
' "$INPUT" > "$OUTPUT"

echo "[#] Saved array-formatted Sudo Version CVE mappings to: $OUTPUT"
