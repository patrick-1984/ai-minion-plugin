#!/bin/sh
# Maintainer step for each Minion release: pin the plugin minion-app to Minion
# vX.Y.Z. Downloads the release's checksums.txt and its sigstore bundle, checks
# the signature with cosign against the release workflow's identity (as
# docs/install/hub-binary.md of Minion does), checks that the four archives the
# launcher uses are listed, then writes bundle/server/checksums.txt (the signed
# file, unchanged), bundle/server/VERSION, the versions of both manifests, and
# packs minion-app.mcpb. Needs curl, cosign, jq and python3.
#
# Usage: sh app/tools/pin-release.sh X.Y.Z
set -eu
APP=$(cd "$(dirname "$0")/.." && pwd)
fail() { printf 'pin-release: %s\n' "$*" >&2; exit 1; }
[ $# -eq 1 ] || fail "usage: pin-release.sh X.Y.Z"
v=${1#v}
case $v in '' | *[!0-9A-Za-z.+-]*) fail "not a version: $1" ;; esac
for t in curl cosign jq python3; do command -v "$t" >/dev/null 2>&1 || fail "$t is needed"; done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base=https://github.com/patrick-1984/ai-minion/releases/download/v$v
curl -fsSL --proto '=https' -o "$tmp/checksums.txt" "$base/checksums.txt"
curl -fsSL --proto '=https' -o "$tmp/checksums.txt.sigstore.json" "$base/checksums.txt.sigstore.json"
cosign verify-blob \
	--bundle "$tmp/checksums.txt.sigstore.json" \
	--certificate-identity "https://github.com/patrick-1984/ai-minion/.github/workflows/release.yml@refs/tags/v$v" \
	--certificate-oidc-issuer https://token.actions.githubusercontent.com \
	"$tmp/checksums.txt" >&2
for a in darwin_arm64.tar.gz darwin_amd64.tar.gz windows_amd64_preview.zip windows_arm64_preview.zip; do
	n=$(awk -v f="minion_${v}_$a" '$2 == f && $1 ~ /^[0-9a-f]+$/ && length($1) == 64' "$tmp/checksums.txt" | wc -l)
	[ "$n" -eq 1 ] || fail "checksums.txt of v$v has no single line for minion_${v}_$a"
done

cp "$tmp/checksums.txt" "$APP/bundle/server/checksums.txt"
printf '%s\n' "$v" >"$APP/bundle/server/VERSION"
for f in "$APP/bundle/manifest.json" "$APP/.claude-plugin/plugin.json"; do
	jq --arg v "$v" '.version = $v' "$f" >"$tmp/m.json"
	cat "$tmp/m.json" >"$f"
done
python3 "$APP/tools/pack.py"
printf 'pinned minion-app to Minion v%s; run sh app/tests/run.sh, then commit\n' "$v" >&2
