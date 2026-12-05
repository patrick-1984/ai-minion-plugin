#!/bin/sh
# Launcher of the Minion app plugin on macOS. The Claude app starts it as
# "/bin/sh <bundle>/server/launch.sh" and talks MCP on its stdin and stdout.
#
# It runs "minion mcp --allow-writes" as the Worker of this Claude app
# installation (MINION_MANAGED_HOST=claude, state folder ~/.minion-claude-app).
# The program is the release archive of the pinned Minion version (VERSION):
# downloaded once over HTTPS, accepted only when its SHA-256 equals the line of
# the pinned checksums.txt (the release's signed list, copied into the plugin),
# and kept in the state folder, so later starts need no network.
# Everything except the server's own protocol goes to stderr (the app's log).
set -eu
umask 077

here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
fail() { printf 'minion-app: %s\n' "$*" >&2; exit 1; }

sha256() {
	if command -v shasum >/dev/null 2>&1; then
		shasum -a 256 "$1"
	else
		sha256sum "$1"
	fi | awk '{ print $1 }'
}

[ -n "${HOME:-}" ] || fail "HOME is not set"
version=$(sed -n '1{s/[[:space:]]//g;p;}' "$here/VERSION")
case $version in
'' | *[!0-9A-Za-z.+-]*) fail "the plugin's VERSION file is not usable" ;;
esac
case $(uname -s) in
Darwin) os=darwin ;;
*) fail "this launcher is for macOS; $(uname -s) is not supported" ;;
esac
case $(uname -m) in
arm64 | aarch64) arch=arm64 ;;
x86_64 | amd64) arch=amd64 ;;
*) fail "unsupported processor $(uname -m)" ;;
esac

state=$HOME/.minion-claude-app
programs=$state/program
dir=$programs/$version
bin=$dir/minion

if [ ! -x "$bin" ]; then
	asset=minion_${version}_${os}_${arch}.tar.gz
	want=$(awk -v f="$asset" '$2 == f || $2 == "*" f { print $1 }' "$here/checksums.txt")
	case $want in
	*[!0-9a-f]* | '') fail "the pinned checksums.txt (Minion $version) has no single line for $asset" ;;
	esac
	[ ${#want} -eq 64 ] || fail "the pinned checksum of $asset is not a SHA-256"

	mkdir -p "$programs"
	tmp=$(mktemp -d "$programs/.fetch-XXXXXX")
	trap 'rm -rf "$tmp"' EXIT
	url=https://github.com/patrick-1984/ai-minion/releases/download/v$version/$asset
	printf 'minion-app: downloading %s\n' "$url" >&2
	# -q first: no ~/.curlrc; stdout belongs to the server.
	curl -q -fsSL --proto '=https' --proto-redir '=https' --tlsv1.2 --retry 2 --connect-timeout 20 --max-time 300 \
		-o "$tmp/$asset" "$url" >&2 || fail "the download of $url failed (the first start needs the network)"
	got=$(sha256 "$tmp/$asset")
	[ "$got" = "$want" ] || fail "$asset does not match the pinned checksum (got $got, want $want): refused"
	mkdir "$tmp/out"
	tar -xzf "$tmp/$asset" -C "$tmp/out" minion || fail "cannot unpack minion from $asset"
	[ -f "$tmp/out/minion" ] && [ ! -L "$tmp/out/minion" ] || fail "$asset holds no program minion"
	chmod 700 "$tmp/out/minion"
	mkdir -p "$dir"
	# One rename: the program is either complete or absent.
	mv -f "$tmp/out/minion" "$bin"
	rm -rf "$tmp"
	trap - EXIT
	# Programs of other versions are no longer used. A folder written in the
	# last day may belong to a launcher of another plugin version starting
	# right now (an update), so it stays until a later download; hidden folders
	# are downloads in progress.
	find "$programs" -mindepth 1 -maxdepth 1 -type d ! -name '.*' ! -name "$version" -mtime +0 -exec rm -rf {} + 2>/dev/null || true
fi

# The guide has people write the Hub address into config.json by hand, which
# gives it mode 0644; the Worker refuses a config file others can read.
chmod 700 "$state"
if [ -f "$state/config.json" ] && [ ! -L "$state/config.json" ]; then
	chmod 600 "$state/config.json"
fi

MINION_MANAGED_HOST=claude
MINION_STATE_DIR=$state
export MINION_MANAGED_HOST MINION_STATE_DIR
exec "$bin" mcp --allow-writes
