#!/usr/bin/env bash
set -euo pipefail

status=$1
header=$2

icon=$( [ "$status" = "success" ] && echo "✅" || echo "⚠️" )

write_header() {
  echo "### ${icon} ${header}"
  echo ""
}

if [[ "$3" == "--link" ]]; then
  url=$4
  label=${5:-coverage report}
  output=$6
  {
    write_header
    echo "[Download ${label}](${url}) from this workflow run."
    echo ""
  } > "$output"
elif [[ "$3" == "--no-report" ]]; then
  output=$4
  {
    write_header
    echo "Coverage report was not generated."
    echo ""
  } > "$output"
else
  input=$3
  output=$4

  fence_lang=""
  case "$input" in
    *.md) fence_lang="" ;;
    *.html|*.htm) fence_lang="html" ;;
    *) fence_lang="" ;;
  esac

  {
    write_header
    echo "<details>"
    echo "<summary>Click to expand</summary>"
    echo ""
    if [[ "$input" != *.md ]]; then
      if [[ -n "$fence_lang" ]]; then
        echo '```'"$fence_lang"
      else
        echo '```'
      fi
    fi
    cat "$input"
    [[ "$input" != *.md ]] && echo '```'
    echo ""
    echo "</details>"
  } > "$output"
fi
