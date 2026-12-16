#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
project=${1:-"$here/.."}
tmp=$(mktemp -d)
trap 'rm -f "$tmp/check" "$tmp/boards"; rmdir "$tmp"' EXIT
"${CXX:-c++}" -std=c++17 -O3 -Wall -Wextra "$here/check_static.cpp" -o "$tmp/check"
"${GODOT:-godot}" --headless --path "$project" --script "$here/export_static.gd" > "$tmp/boards"
"$tmp/check" < "$tmp/boards"
