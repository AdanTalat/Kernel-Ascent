#!/bin/bash
# Author: TheLeopard65
#
# Script Title: Bash Array Creator for Permissions
# Description: Converts a JSON permissions list into Bash arrays for each category.
#
# Example usage: ./perms-BAC.sh ../database/Permissions-List.json ../database/Permissions-Bash-Arrays.sh

show_help() {
    echo "Usage: $0 <input-json> <output-sh>"
    echo
    echo "Converts a JSON mapping of permission categories into separate Bash arrays."
    echo
    echo "Arguments:"
    echo "  input-json  Path to the input JSON file containing the permissions lists"
    echo "  output-sh   Path to the output .sh file where the Bash arrays will be written"
    echo
    echo "Example:"
    echo "  $0 ../database/Permissions-List.json ../database/Permissions-Bash-Arrays.sh"
    exit 0
}

if [[ $# -eq 0 || "$1" == "-h" || "$1" == "--help" || $# -lt 2 ]]; then
    show_help
fi

INPUT="${1:-../database/Permissions-List.json}"
OUTPUT="${2:-../database/Permissions-Bash-Arrays.sh}"

if [[ ! -f "$INPUT" ]]; then
    echo "[!] Error: Input file not found: $INPUT"
    exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
    echo "[!] Error: 'jq' is not installed. Please install it using: sudo apt install jq"
    exit 1
fi

for key in $(jq -r 'keys[]' "$INPUT"); do
    array_content=$(jq -r --arg k "$key" '.[$k][]' "$INPUT" | sed 's/^/"/;s/$/"/' | paste -sd " " -)
    echo "declare -a $key=($array_content)" >> "$OUTPUT"
done

echo "[#] Saved Array-formatted binary mappings to: $OUTPUT"
