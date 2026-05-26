#!/usr/bin/env bash
set -euo pipefail

status=$1
header=$2

icon=$( [ "$status" = "success" ] && echo "✅" || echo "⚠️" )

write_header() {
  echo "### ${icon} ${header}"
  echo ""
}

if [[ "$3" == "--no-report" ]]; then
  output=$4
  {
    write_header
    echo "Coverage report was not generated."
    echo ""
  } > "$output"
else
  url=$3
  label=${4:-coverage report}
  output=$5
  {
    write_header
    echo "[View ${label}](${url})"
    echo ""
  } > "$output"
fi
