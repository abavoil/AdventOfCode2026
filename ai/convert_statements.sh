#!/usr/bin/env bash
# Convert downloaded Advent of Code HTML pages into plain-text puzzle statements.
# A source HTML file is deleted only after its statement is converted successfully.
set -u

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
DATA_DIR="$ROOT/data"
OUT_DIR="$ROOT/ai/statements"

mkdir -p "$OUT_DIR" || exit 1

for tool in xmllint pandoc; do
    command -v "$tool" >/dev/null 2>&1 || { echo "error: $tool not found" >&2; exit 1; }
done

errors=0
found=0

# Filenames contain spaces, so read NUL-delimited paths from find.
while IFS= read -r -d '' file; do
    # Only pages that look like an AoC day statement are converted.
    grep -q '<article class="day-desc">' "$file" 2>/dev/null || continue
    found=$((found + 1))

    day=$(sed -n 's/.*<title>Day \([0-9][0-9]*\).*/\1/p' "$file" | head -n 1)
    if [ -z "$day" ]; then
        day=$(sed -n 's/.*--- Day \([0-9][0-9]*\):.*/\1/p' "$file" | head -n 1)
    fi
    if [ -z "$day" ]; then
        echo "error: no day number in $file" >&2
        errors=$((errors + 1))
        continue
    fi
    day=$(printf '%02d' "$day")

    out="$OUT_DIR/day${day}_statement.md"
    tmp="$OUT_DIR/.day${day}_statement.md.tmp"

    if ! xmllint --html --xpath '//article[contains(@class,"day-desc")]' "$file" 2>/dev/null \
        | pandoc -f html -t plain --wrap=none 2>/dev/null > "$tmp"; then
        echo "error: conversion failed for $file" >&2
        rm -f "$tmp"
        errors=$((errors + 1))
        continue
    fi
    if [ ! -s "$tmp" ]; then
        echo "error: empty conversion for $file" >&2
        rm -f "$tmp"
        errors=$((errors + 1))
        continue
    fi

    mv "$tmp" "$out" || { echo "error: could not write $out" >&2; errors=$((errors + 1)); continue; }
    rm -f "$file" || { echo "error: could not remove $file" >&2; errors=$((errors + 1)); continue; }
    echo "converted: $file -> ai/statements/day${day}_statement.md ($(wc -c < "$out" | tr -d ' ') bytes)"
done < <(find "$DATA_DIR" "$OUT_DIR" -type f -name '*.html' -print0 2>/dev/null)

[ "$found" -eq 0 ] && echo "no AoC HTML found; nothing to do."

[ "$errors" -eq 0 ] || exit 1
