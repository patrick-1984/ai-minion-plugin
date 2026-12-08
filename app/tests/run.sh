#!/bin/sh
# Offline tests of the minion-app plugin: the macOS launcher (with fake curl
# and uname on PATH and fixture archives, never the network), the bundle and
# the manifests. POSIX sh; needs jq, python3, tar, unzip and shasum or
# sha256sum. The Windows half (fetch.ps1) is tested by tests/fetch-test.ps1.
set -u
APP=$(cd "$(dirname "$0")/.." && pwd)
pass=0
fail=0
ok() { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
ko() { fail=$((fail + 1)); printf 'FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '     %s\n' "$2"; }
check() { if eval "$2"; then ok "$1"; else ko "$1" "$2"; fi; }
sum256() { if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1"; else sha256sum "$1"; fi | awk '{print $1}'; }

# --pinned: the release check. The plugin may be published only when the
# bundle is pinned: one SHA-256 line for each archive the launchers fetch.
if [ "${1:-}" = --pinned ]; then
	V=$(sed -n 1p "$APP/bundle/server/VERSION")
	for a in darwin_arm64.tar.gz darwin_amd64.tar.gz windows_amd64_preview.zip windows_arm64_preview.zip; do
		n=$(awk -v f="minion_${V}_$a" '$2 == f && $1 ~ /^[0-9a-f]+$/ && length($1) == 64' "$APP/bundle/server/checksums.txt" | wc -l)
		if [ "$n" -eq 1 ]; then ok "pinned: minion_${V}_$a"; else ko "pinned: minion_${V}_$a (run tools/pin-release.sh $V)"; fi
	done
	check "the packed bundle is the pinned one" "python3 '$APP/tools/pack.py' --check >/dev/null"
	echo "passed $pass, failed $fail"
	[ "$fail" -eq 0 ]
	exit
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT INT TERM

echo "# manifests and bundle"
P=$APP/.claude-plugin/plugin.json
M=$APP/bundle/manifest.json
V=$(sed -n 1p "$APP/bundle/server/VERSION")
check "plugin.json is valid JSON" "jq -e . '$P' >/dev/null"
check "plugin name minion-app" "[ \"\$(jq -r .name '$P')\" = minion-app ]"
check "plugin version = pinned Minion version" "[ \"\$(jq -r .version '$P')\" = '$V' ]"
check "bundle version = pinned Minion version" "[ \"\$(jq -r .version '$M')\" = '$V' ]"
check "plugin server is the bundle" "[ \"\$(jq -r .mcpServers '$P')\" = ./minion-app.mcpb ] && [ -f '$APP/minion-app.mcpb' ]"
check "no bin/ in the plugin" "[ ! -e '$APP/bin' ] && [ -z \"\$(find '$APP' -type d -name bin)\" ]"
check "macOS command" "[ \"\$(jq -r '.server.mcp_config.command' '$M')\" = /bin/sh ] && jq -e '.server.mcp_config.args == [\"\${__dirname}/server/launch.sh\"]' '$M' >/dev/null"
check "Windows command" "jq -e '.server.mcp_config.platform_overrides.win32 == {\"command\":\"cmd.exe\",\"args\":[\"/d\",\"/c\",\"\${__dirname}\\\\server\\\\launch.cmd\"]}' '$M' >/dev/null"
check "Hub address option is optional with an empty default" "jq -e '.user_config.hub_url.required == false and .user_config.hub_url.default == \"\" and .server.mcp_config.env.MINION_SERVER == \"\${user_config.hub_url}\"' '$M' >/dev/null"
check "platforms darwin and win32" "jq -e '.compatibility.platforms == [\"darwin\",\"win32\"]' '$M' >/dev/null"
check "launch.cmd has CRLF line ends" "[ \"\$(tr -cd '\r' <'$APP/bundle/server/launch.cmd' | wc -c)\" -eq \"\$(wc -l <'$APP/bundle/server/launch.cmd')\" ]"
check "minion-app.mcpb is a fresh pack of bundle/" "python3 '$APP/tools/pack.py' --check >/dev/null"
check "launch.sh is POSIX sh" "sh -n '$APP/bundle/server/launch.sh'"

echo "# macOS launcher"
FAKE=$WORK/fake
FIX=$WORK/fixtures
mkdir -p "$FAKE" "$FIX/prog"
# uname: macOS on Apple silicon unless FAKE_ARCH says otherwise.
cat >"$FAKE/uname" <<'EOF'
#!/bin/sh
case ${1:-} in -m) echo "${FAKE_ARCH:-arm64}" ;; *) echo "${FAKE_OS:-Darwin}" ;; esac
EOF
# curl: serves the fixture named like the URL's last part; logs each call;
# FAKE_OFFLINE makes it fail like a missing network.
cat >"$FAKE/curl" <<'EOF'
#!/bin/sh
out= url=
# A user's ~/.curlrc can make curl print to stdout; the launcher must turn it
# off (-q first) and keep curl's stdout away from the server's.
[ "${1:-}" = -q ] || echo "curl was called without -q first" >>"$FAKE_LOG.bad"
echo "curl output on stdout"
while [ $# -gt 0 ]; do
	case $1 in -o) out=$2; shift ;; --proto | --proto-redir | --retry) shift ;; -*) ;; *) url=$1 ;; esac
	shift
done
echo "$url" >>"$FAKE_LOG"
[ -z "${FAKE_OFFLINE:-}" ] || exit 6
case $url in https://github.com/patrick-1984/ai-minion/releases/download/*) ;; *) exit 22 ;; esac
cp "$FAKE_FIXTURES/${url##*/}" "$out" 2>/dev/null || exit 22
EOF
# The program: reports its arguments, the mode settings and one stdin line.
cat >"$FIX/prog/minion" <<'EOF'
#!/bin/sh
read -r line
echo "args=$* mode=$MINION_MANAGED_HOST state=$MINION_STATE_DIR server=${MINION_SERVER-unset} stdin=$line"
EOF
chmod 755 "$FAKE/uname" "$FAKE/curl" "$FIX/prog/minion"
for v in 9.8.7 9.8.8; do
	for a in arm64 amd64; do
		# Each archive's program differs (by a comment), as real builds do.
		mkdir -p "$FIX/prog-$v-$a"
		{ cat "$FIX/prog/minion"; printf '# build %s %s\n' "$v" "$a"; } >"$FIX/prog-$v-$a/minion"
		chmod 755 "$FIX/prog-$v-$a/minion"
		printf '%s %s\n' "$v" "$a" >"$FIX/prog-$v-$a/LICENSE"
		tar -czf "$FIX/minion_${v}_darwin_$a.tar.gz" -C "$FIX/prog-$v-$a" minion LICENSE
	done
done
printf 'not the program\n' >"$FIX/minion_9.8.6_darwin_arm64.tar.gz"
export FAKE_LOG="$WORK/curl.log" FAKE_FIXTURES="$FIX"

# bundle VERSION CHECKSUMS: a copy of the bundle's server folder with these pins.
bundle() {
	B=$WORK/bundle-$1
	rm -rf "$B"
	mkdir -p "$B"
	cp "$APP/bundle/server/launch.sh" "$B/"
	printf '%s\n' "$1" >"$B/VERSION"
	printf '%s' "$2" >"$B/checksums.txt"
}
pins() { # the checksums.txt lines of version $1, as the release writes them
	for f in "$FIX"/minion_"$1"_*; do printf '%s  %s\n' "$(sum256 "$f")" "${f##*/}"; done
}
HOMEDIR=$WORK/home
mkdir -p "$HOMEDIR"
run() { # run the launcher of bundle $B; stdin "ping"; output in $OUT, status in $RC
	OUT=$(echo ping | env -u MINION_MANAGED_HOST -u MINION_STATE_DIR -u MINION_SERVER HOME="$HOMEDIR" PATH="$FAKE:/usr/bin:/bin" "$@" sh "$B/launch.sh" 2>"$WORK/err")
	RC=$?
}
calls() { [ -f "$FAKE_LOG" ] && wc -l <"$FAKE_LOG" | tr -d ' ' || echo 0; }
STATE=$HOMEDIR/.minion-claude-app

bundle 9.8.7 "$(pins 9.8.7)"
run MINION_SERVER=https://hub.example
check "first start runs minion mcp --allow-writes" "[ $RC -eq 0 ] && [ \"\$OUT\" = 'args=mcp --allow-writes mode=claude state=$STATE server=https://hub.example stdin=ping' ]"
check "curl: -q first, nothing on the server's stdout" "[ ! -e '$FAKE_LOG.bad' ]"
check "first start downloaded the pinned asset once" "[ \"\$(calls)\" = 1 ] && grep -qx 'https://github.com/patrick-1984/ai-minion/releases/download/v9.8.7/minion_9.8.7_darwin_arm64.tar.gz' '$FAKE_LOG'"
check "the program is cached in the state folder" "[ -x '$STATE/programs/9.8.7-arm64/minion' ] && [ ! -e '$STATE/program' ]"
check "the cache records the pinned archive and the program" "[ \"\$(cat '$STATE/programs/9.8.7-arm64/minion.sum')\" = \"\$(sum256 '$FIX/minion_9.8.7_darwin_arm64.tar.gz') \$(sum256 '$FIX/prog-9.8.7-arm64/minion')\" ]"
check "the state folder is private" "[ \"\$(ls -ld '$STATE' | cut -c1-10)\" = drwx------ ]"
check "no download left behind" "[ -z \"\$(ls -A '$STATE/programs' | grep -v '^9.8.7-arm64\$')\" ]"

printf '{"server": "https://hub.example"}' >"$STATE/config.json"
chmod 644 "$STATE/config.json"
chmod 755 "$STATE"
run FAKE_OFFLINE=1
check "a hand-written config.json and the state folder are made private" "[ \"\$(ls -l '$STATE/config.json' | cut -c1-10)\" = -rw------- ] && [ \"\$(ls -ld '$STATE' | cut -c1-10)\" = drwx------ ]"
check "offline start uses the cache" "[ $RC -eq 0 ] && case \"\$OUT\" in 'args=mcp --allow-writes mode=claude'*'server=unset stdin=ping') true ;; *) false ;; esac"
check "offline start did not download" "[ \"\$(calls)\" = 1 ]"

rm -rf "$STATE" "$FAKE_LOG"
run FAKE_OFFLINE=1
check "first start without network fails" "[ $RC -ne 0 ] && [ -z \"\$OUT\" ] && grep -q 'needs the network' '$WORK/err'"
check "nothing cached after a failed download" "[ ! -e '$STATE/programs/9.8.7-arm64' ] && [ -z \"\$(ls -A '$STATE/programs')\" ]"

rm -rf "$STATE" "$FAKE_LOG"
bundle 9.8.7 "$(pins 9.8.7 | awk '/arm64/ { $1 = "0000000000000000000000000000000000000000000000000000000000000000" } { print $1 "  " $2 }')"
run
check "a wrong checksum is refused" "[ $RC -ne 0 ] && [ -z \"\$OUT\" ] && grep -q 'does not match the pinned checksum' '$WORK/err'"
check "nothing cached or run after a wrong checksum" "[ ! -e '$STATE/programs/9.8.7-arm64' ] && [ -z \"\$(ls -A '$STATE/programs')\" ]"

rm -rf "$STATE" "$FAKE_LOG"
bundle 9.8.6 "$(pins 9.8.6)"
bad=$(sum256 "$FIX/minion_9.8.7_darwin_arm64.tar.gz")
bundle 9.8.6 "$bad  minion_9.8.6_darwin_arm64.tar.gz
"
run
check "another file under the pinned name is refused" "[ $RC -ne 0 ] && grep -q 'does not match the pinned checksum' '$WORK/err' && [ ! -e '$STATE/programs/9.8.6-arm64' ]"

rm -rf "$STATE" "$FAKE_LOG"
bundle 9.8.7 "$(pins 9.8.7 | grep -v arm64)"
run
check "an asset missing from checksums.txt is refused without a download" "[ $RC -ne 0 ] && grep -q 'has no single line for minion_9.8.7_darwin_arm64.tar.gz' '$WORK/err' && [ \"\$(calls)\" = 0 ]"
bundle 9.8.7 ""
run
check "an empty checksums.txt is refused" "[ $RC -ne 0 ] && grep -q 'has no single line' '$WORK/err'"
bundle 9.8.7 "$(pins 9.8.7; pins 9.8.7)"
run
check "a duplicated line is refused" "[ $RC -ne 0 ] && grep -q 'has no single line' '$WORK/err'"

echo "# the kept program"
rm -rf "$STATE" "$FAKE_LOG"
bundle 9.8.7 "$(pins 9.8.7)"
run
P=$STATE/programs/9.8.7-arm64
printf 'damaged\n' >>"$P/minion"
run FAKE_OFFLINE=1
check "a damaged program is not run" "[ $RC -ne 0 ] && [ -z \"\$OUT\" ] && grep -q 'needs the network' '$WORK/err'"
run
check "a damaged program is downloaded again and runs" "[ $RC -eq 0 ] && [ \"\$(calls)\" = 3 ] && cmp -s '$P/minion' '$FIX/prog-9.8.7-arm64/minion' && case \"\$OUT\" in 'args=mcp --allow-writes'*) true ;; *) false ;; esac"
rm -f "$P/minion.sum"
run
check "a program without its record is downloaded again" "[ $RC -eq 0 ] && [ \"\$(calls)\" = 4 ] && [ -f '$P/minion.sum' ]"
bundle 9.8.7 "$(pins 9.8.7 | awk '/arm64/ { $1 = "1111111111111111111111111111111111111111111111111111111111111111" } { print $1 "  " $2 }')"
run FAKE_OFFLINE=1
check "a program of another pin is not run" "[ $RC -ne 0 ] && [ -z \"\$OUT\" ]"
bundle 9.8.7 "$(pins 9.8.7)"
run FAKE_OFFLINE=1
check "an offline start runs the valid kept program" "[ $RC -eq 0 ] && [ \"\$(calls)\" = 5 ]"

# A failed hash never matches a record.
mkdir -p "$WORK/nohash"
printf '#!/bin/sh\nexit 1\n' >"$WORK/nohash/shasum"
cp "$WORK/nohash/shasum" "$WORK/nohash/sha256sum"
chmod 755 "$WORK/nohash/shasum" "$WORK/nohash/sha256sum"
printf '%s \n' "$(sum256 "$FIX/minion_9.8.7_darwin_arm64.tar.gz")" >"$P/minion.sum"
run FAKE_OFFLINE=1 PATH="$WORK/nohash:$FAKE:/usr/bin:/bin"
check "a failed hash does not run the kept program" "[ $RC -ne 0 ] && [ -z \"\$OUT\" ]"
run FAKE_OFFLINE=1
check "a record without the program's checksum is not trusted" "[ $RC -ne 0 ] && [ -z \"\$OUT\" ]"
run
n=$(calls)

echo "# processors and versions"
run FAKE_ARCH=x86_64
check "Intel Macs (and Rosetta) get the amd64 archive in a folder of its own" "[ $RC -eq 0 ] && grep -q 'minion_9.8.7_darwin_amd64.tar.gz' '$FAKE_LOG' && cmp -s '$STATE/programs/9.8.7-amd64/minion' '$FIX/prog-9.8.7-amd64/minion' && cmp -s '$P/minion' '$FIX/prog-9.8.7-arm64/minion'"
n=$(calls)
run FAKE_OFFLINE=1
check "the arm64 program still starts offline next to the amd64 one" "[ $RC -eq 0 ] && [ \"\$(calls)\" = $n ]"
bundle 9.8.8 "$(pins 9.8.8)"
run
check "a new version downloads its program" "[ $RC -eq 0 ] && [ -x '$STATE/programs/9.8.8-arm64/minion' ] && grep -q 'v9.8.8/minion_9.8.8_darwin_arm64' '$FAKE_LOG'"
touch -t 202001010000 "$P" "$STATE/programs/9.8.7-amd64"
rm -rf "$STATE/programs/9.8.8-arm64"
run
check "no version is removed: an older one stays after the next download" "[ $RC -eq 0 ] && [ -x '$P/minion' ] && [ -x '$STATE/programs/9.8.7-amd64/minion' ]"
bundle 9.8.7 "$(pins 9.8.7)"
run FAKE_OFFLINE=1
check "the older version's launcher still starts offline after the update" "[ $RC -eq 0 ] && case \"\$OUT\" in 'args=mcp --allow-writes'*) true ;; *) false ;; esac"
# A launcher before 0.33.2 (plugin 0.5.1) removed the older folders of
# program/ when it downloaded, with this command (copied as it was); the kept
# programs in programs/ are out of its reach.
mkdir -p "$STATE/program/9.8.5"
touch -t 202001010000 "$STATE/program/9.8.5"
programs=$STATE/program version=9.8.8
find "$programs" -mindepth 1 -maxdepth 1 -type d ! -name '.*' ! -name "$version" -mtime +0 -exec rm -rf {} + 2>/dev/null || true
check "the cleanup of launchers before 0.33.2 leaves the kept programs alone" "[ ! -e '$STATE/program/9.8.5' ] && [ -x '$P/minion' ] && [ -x '$STATE/programs/9.8.7-amd64/minion' ]"

run FAKE_OS=Linux
check "only macOS" "[ $RC -ne 0 ] && grep -q 'for macOS' '$WORK/err'"
# shellcheck disable=SC2016 # the placeholder, unexpanded
run MINION_SERVER='${user_config.hub_url}'
check "the Hub address is passed on as the app gave it" "case \"\$OUT\" in *'server=\${user_config.hub_url} '*) true ;; *) false ;; esac"

echo
echo "passed $pass, failed $fail"
[ "$fail" -eq 0 ]
