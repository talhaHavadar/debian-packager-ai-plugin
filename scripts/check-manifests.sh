#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
fail=0
for f in .claude-plugin/marketplace.json .agents/plugins/marketplace.json \
	plugins/debian-packager/.claude-plugin/plugin.json \
	plugins/debian-packager/.codex-plugin/plugin.json \
	plugins/debian-packager/.mcp.json; do
	python3 -I -c 'import json,sys; json.load(open(sys.argv[1]))' "$f" || { echo "invalid JSON: $f"; fail=1; }
done
for d in plugins/debian-packager/skills/*/; do
	f=${d}SKILL.md
	name=$(basename "$d")
	[ -f "$f" ] || { echo "missing $f"; fail=1; continue; }
	[ "$(sed -n 1p "$f")" = "---" ] || { echo "$f: no frontmatter"; fail=1; continue; }
	fm=$(sed -n '2,/^---$/p' "$f")
	echo "$fm" | grep -q "^name: $name\$" || { echo "$f: name must be $name"; fail=1; }
	echo "$fm" | grep -q "^description: ." || { echo "$f: missing description"; fail=1; }
done
exit $fail
