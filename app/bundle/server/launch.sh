#!/bin/sh
# Launcher of the Minion app plugin on macOS. The Claude app starts it as
# "/bin/sh <bundle>/server/launch.sh" and talks MCP on its stdin and stdout.
#
# It runs "minion mcp --allow-writes" as the Worker of this Claude app
# installation (MINION_MANAGED_HOST=claude, state folder ~/.minion-claude-app).
# The program is the release archive of the pinned Minion version (VERSION):
# downloaded once over HTTPS, accepted only when its SHA-256 equals the line of
# the pinned checksums.txt (the release's signed list, copied into the plugin),
# and kept in the state folder, so later starts need no network; every start
# checks the kept program against that pin.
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

# digest: the SHA-256 of a file, failing unless it is one (a failed hash
# must never match a record).
digest() {
	h=$(sha256 "$1")
	case $h in *[!0-9a-f]* | '') return 1 ;; esac
	[ ${#h} -eq 64 ] && printf '%s\n' "$h"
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
asset=minion_${version}_${os}_${arch}.tar.gz
want=$(awk -v f="$asset" '$2 == f || $2 == "*" f { print $1 }' "$here/checksums.txt")
case $want in
*[!0-9a-f]* | '') fail "the pinned checksums.txt (Minion $version) has no single line for $asset" ;;
esac
[ ${#want} -eq 64 ] || fail "the pinned checksum of $asset is not a SHA-256"

# One folder per version and processor (a Mac runs arm64 and, under Rosetta,
# amd64 launchers). It lies in programs/, which no launcher cleans up: a
# program is never deleted while another launcher may start it. (Launchers
# before 0.33.2 used program/ and remove its older folders.)
programs=$state/programs
dir=$programs/$version-$arch
bin=$dir/minion

# valid: the program in $dir was unpacked from the pinned archive and is
# unchanged since. minion.sum holds "<archive SHA-256> <program SHA-256>",
# written after a verified download; a damaged program, or one made for
# another pin, does not match and is downloaded again.
valid() {
	[ -f "$bin" ] && [ ! -L "$bin" ] && [ -x "$bin" ] && [ -f "$dir/minion.sum" ] || return 1
	d=$(digest "$bin") || return 1
	[ "$(cat "$dir/minion.sum")" = "$want $d" ]
}

if ! valid; then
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
	d=$(digest "$tmp/out/minion") || fail "cannot compute the SHA-256 of the unpacked program"
	printf '%s %s\n' "$want" "$d" >"$tmp/out/minion.sum"
	mkdir -p "$dir"
	# A launcher that was faster may have put the program there meanwhile:
	# a valid one stays. Otherwise one rename each: the program is either
	# complete or absent, and a launcher that starts the old file keeps it.
	if ! valid; then
		mv -f "$tmp/out/minion" "$bin"
		mv -f "$tmp/out/minion.sum" "$dir/minion.sum"
	fi
	rm -rf "$tmp"
	trap - EXIT
	valid || fail "the program in $dir does not match its pinned checksum after the download"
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
