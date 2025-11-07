#!/bin/bash

INPUT="Kernel-CVEs-List.json"
OUTPUT="Kernel-CVEs-List-L3Y.json"
THRESHOLD_YEAR=$(( $(date +%Y) - 3 ))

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

echo "[#] Saved filtered mappings of last 3 years of Kernel CVEs to $OUTPUT."
