#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

version=${1:-}
claude_json=plugins/debian-packager/.claude-plugin/plugin.json
codex_json=plugins/debian-packager/.codex-plugin/plugin.json

die() {
	echo "release: $*" >&2
	exit 1
}

[ -n "$version" ] || die "usage: scripts/release.sh X.Y.Z"
printf '%s' "$version" | grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$' ||
	die "'$version' is not X.Y.Z"
[ -z "$(git status --porcelain)" ] || die "the working tree is not clean"
git rev-parse -q --verify "refs/tags/v$version" >/dev/null && die "tag v$version already exists"

scripts/check-manifests.sh || die "manifests are not valid or their versions differ"
current=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$claude_json")

newer=$(python3 -I - "$current" "$version" <<'PY'
import sys
a, b = (tuple(int(x) for x in v.split(".")) for v in sys.argv[1:3])
print("yes" if b > a else "no")
PY
)
[ "$newer" = yes ] || die "$version is not greater than the current version $current"

python3 -I - "$version" "$claude_json" "$codex_json" .claude-plugin/marketplace.json .agents/plugins/marketplace.json <<'PY'
import json, re, sys
version, *files = sys.argv[1:]
for f in files:
    text = open(f).read()
    data = json.loads(text)
    if "plugins" in data:
        if not any("version" in p for p in data["plugins"]):
            continue
        pat = r'("name": "debian-packager"[^{}]*?"version": )"[^"]*"'
        new, n = re.subn(pat, lambda m: m.group(1) + '"' + version + '"', text, flags=re.S)
    else:
        new, n = re.subn(r'^(  "version": )"[^"]*"', lambda m: m.group(1) + '"' + version + '"', text, count=1, flags=re.M)
    if n != 1:
        sys.exit("could not update version in " + f)
    json.loads(new)
    open(f, "w").write(new)
PY

scripts/check-manifests.sh || die "manifests are not valid after the update"
git add "$claude_json" "$codex_json" .claude-plugin/marketplace.json .agents/plugins/marketplace.json
git commit -q -m "Release $version"
git tag -a "v$version" -m "Release $version"
echo "Released $version. Push with: git push origin main v$version"
