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
versions=$(python3 -I - <<'PY'
import json
def plugin_versions():
    out = {}
    for f in ("plugins/debian-packager/.claude-plugin/plugin.json",
              "plugins/debian-packager/.codex-plugin/plugin.json"):
        out[f] = json.load(open(f)).get("version")
    for f in (".claude-plugin/marketplace.json", ".agents/plugins/marketplace.json"):
        for p in json.load(open(f)).get("plugins", []):
            if "version" in p:
                out[f + ":" + p["name"]] = p["version"]
    return out
v = plugin_versions()
for k, x in v.items():
    print(k, x)
PY
) || { echo "could not read versions"; exit 1; }
if [ "$(echo "$versions" | awk '{print $2}' | sort -u | wc -l | tr -d " ")" != 1 ] ||
	echo "$versions" | awk '{print $2}' | grep -qx None; then
	echo "version mismatch or missing:"
	echo "$versions"
	fail=1
fi
exit $fail
