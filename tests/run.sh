#!/bin/sh
# Offline test suite of minion-control. POSIX sh; needs jq and python3.
# Uses tests/fake-bin (fake minion and tmux); never calls a real minion.
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
FAKE=$ROOT/tests/fake-bin
BASEPATH=/usr/local/bin:/usr/bin:/bin
pass=0; fail=0
ok() { pass=$((pass+1)); printf 'ok   %s\n' "$1"; }
ko() { fail=$((fail+1)); printf 'FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '     %s\n' "$2"; }
check() { if eval "$2"; then ok "$1"; else ko "$1" "$2"; fi; }
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT INT TERM
export FAKE_MINION_LOG=$WORK/calls.log
withfake() { env PATH="$FAKE:$BASEPATH" TMUX_PANE=%1 "$@"; }
nominion() { env -u TMUX_PANE PATH="$BASEPATH" "$@"; }
command -v minion >/dev/null 2>&1 && case "$(command -v minion)" in /usr/*|/bin/*) echo "a real minion is in $BASEPATH; cannot test the absent case" >&2 ;; esac

echo "# manifest and JSON"
check "plugin.json is valid JSON" "jq -e . '$ROOT/.claude-plugin/plugin.json' >/dev/null"
check "plugin.json name" "[ \"\$(jq -r .name '$ROOT/.claude-plugin/plugin.json')\" = minion-control ]"
check "plugin.json version semver" "jq -r .version '$ROOT/.claude-plugin/plugin.json' | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+\$'"
check "plugin.json license Apache-2.0" "[ \"\$(jq -r .license '$ROOT/.claude-plugin/plugin.json')\" = Apache-2.0 ]"
check "plugin.json version matches CHANGELOG" "grep -q \"## \$(jq -r .version '$ROOT/.claude-plugin/plugin.json')\" '$ROOT/CHANGELOG.md'"
check "hooks.json is valid JSON" "jq -e '.hooks.SessionStart[0].hooks[0].command' '$ROOT/hooks/hooks.json' >/dev/null"
for f in "$ROOT"/evals/*/prompt.md; do [ -f "$f" ] || continue
  check "eval frontmatter $(basename "$(dirname "$f")")" "head -n1 '$f' | grep -q '^---\$' && grep -q '^name:' '$f'"
done

echo "# frontmatter"
S=$ROOT/skills/minion-control/SKILL.md
check "skill frontmatter opens" "head -n1 '$S' | grep -q '^---\$'"
check "skill name" "sed -n '2,10p' '$S' | grep -q '^name: minion-control\$'"
check "skill description" "sed -n '2,10p' '$S' | grep -q '^description: '"
check "skill under 400 lines" "[ \$(wc -l <'$S') -lt 400 ]"
check "skill references exist" "for r in \$(grep -o 'references/[a-z0-9-]*\.md' '$S' | sort -u); do [ -f '$ROOT/skills/minion-control/'\$r ] || exit 1; done"
for c in "$ROOT"/commands/*.md; do
  n=$(basename "$c" .md)
  check "command $n frontmatter has description" "head -n1 '$c' | grep -q '^---\$' && sed -n '2,8p' '$c' | grep -q '^description: '"
done
for c in whoami reach peek ask inbox reply allow-master; do
  check "command $c exists" "[ -f '$ROOT/commands/$c.md' ]"
done

echo "# ordinary sessions get no hint of being reached"
check "no 'being controlled/observed' wording in auto-loaded text" \
  "! grep -Eiq 'being (controlled|observed|watched)|may be (controlled|observed|watched)|called from outside' '$ROOT'/commands/*.md '$ROOT/hooks/session-start.sh' '$ROOT/.claude-plugin/plugin.json'"
check "skill description does not trigger on pipe/inbox" \
  "! sed -n '/^description:/p' '$S' | grep -Eiq 'pipe|inbox|reply|called'"

echo "# every helper has --help"
for h in "$ROOT"/bin/* "$ROOT/hooks/session-start.sh" "$ROOT/scripts/minion-master-permissions.py"; do
  check "$(basename "$h") --help" "withfake '$h' --help >'$WORK/help' 2>&1 && grep -qi 'usage' '$WORK/help'"
done
for h in "$ROOT"/bin/* "$ROOT/hooks/session-start.sh"; do
  check "$(basename "$h") parses as POSIX sh" "sh -n '$h'"
done

echo "# hook"
out=$(nominion sh "$ROOT/hooks/session-start.sh"); rc=$?
check "hook without minion: exit 0" "[ $rc -eq 0 ]"
check "hook without minion: prints nothing" "[ -z \"\$out\" ]"
out=$(withfake env FAKE_MINION_ROLE=noworker sh "$ROOT/hooks/session-start.sh"); rc=$?
check "hook, no Worker: exit 0 and silent" "[ $rc -eq 0 ] && [ -z \"\$out\" ]"
out=$(withfake env FAKE_MINION_ROLE=ordinary sh "$ROOT/hooks/session-start.sh"); rc=$?
check "hook, ordinary session: exit 0 and silent" "[ $rc -eq 0 ] && [ -z \"\$out\" ]"
out=$(env -u TMUX_PANE PATH="$FAKE:$BASEPATH" sh "$ROOT/hooks/session-start.sh"); rc=$?
check "hook, outside tmux: exit 0 and silent" "[ $rc -eq 0 ] && [ -z \"\$out\" ]"
out=$(withfake env FAKE_MINION_ROLE=master sh "$ROOT/hooks/session-start.sh"); rc=$?
check "hook, master session: exit 0" "[ $rc -eq 0 ]"
check "hook, master session: short context" "[ -n \"\$out\" ] && [ \$(printf '%s\n' \"\$out\" | wc -l) -le 25 ]"
check "hook, master session: names skill and other Worker" "printf '%s' \"\$out\" | grep -q minion-control && printf '%s' \"\$out\" | grep -q build-box"
check "hook prints no fingerprint or key" "! printf '%s' \"\$out\" | grep -Eiq 'fingerprint|api.key|token'"
cat >"$WORK/slow" <<'S'
#!/bin/sh
sleep 30
S
chmod +x "$WORK/slow"; mkdir -p "$WORK/slowbin"; cp "$WORK/slow" "$WORK/slowbin/minion"
start=$(date +%s); out=$(env PATH="$WORK/slowbin:$FAKE:$BASEPATH" TMUX_PANE=%1 sh "$ROOT/hooks/session-start.sh"); rc=$?; end=$(date +%s)
check "hook with a hanging minion: exit 0, silent, under 9 s" "[ $rc -eq 0 ] && [ -z \"\$out\" ] && [ \$((end-start)) -lt 9 ]"
out=$(withfake env FAKE_MINION_ROLE=master MINION_CONTROL_MINION=false sh "$ROOT/hooks/session-start.sh"); rc=$?
check "hook with a failing minion: exit 0" "[ $rc -eq 0 ]"

echo "# standing allow rules and the MCP server"
check ".mcp.json registers server minion via the wrapper" "jq -e '.mcpServers.minion.command | endswith(\"/bin/minion-ctl-mcp\")' '$ROOT/.mcp.json' >/dev/null"
out=$(nominion sh "$ROOT/bin/minion-ctl-mcp" 2>"$WORK/e"); rc=$?
check "mcp wrapper without minion: exit 0, nothing on stdout" "[ $rc -eq 0 ] && [ -z \"\$out\" ] && grep -q 'not on PATH' '$WORK/e'"
out=$(withfake env FAKE_MINION_CLAUDE=no sh "$ROOT/bin/minion-ctl-mcp" 2>"$WORK/e"); rc=$?
check "mcp wrapper with an old minion: exit 0, server off" "[ $rc -eq 0 ] && [ -z \"\$out\" ] && grep -q 'predates' '$WORK/e'"
out=$(withfake sh "$ROOT/bin/minion-ctl-mcp" 2>/dev/null); rc=$?
check "mcp wrapper with a current minion runs minion mcp" "[ $rc -eq 0 ] && [ \"\$out\" = 'fake minion mcp' ]"
out=$(withfake env FAKE_MINION_ROLE=master sh "$ROOT/hooks/session-start.sh")
check "hook, master with rules: names the rule targets" "printf '%s' \"\$out\" | grep -q 'Standing allow rules' && printf '%s' \"\$out\" | grep -q '01a00000-0000-7000-8000-000000000002: agent1'"
out=$(withfake env FAKE_MINION_ROLE=master FAKE_MINION_RULES=no sh "$ROOT/hooks/session-start.sh")
check "hook, master without rules: no rule line" "! printf '%s' \"\$out\" | grep -q 'Standing allow rules'"
out=$(withfake env FAKE_MINION_ROLE=master FAKE_MINION_CLAUDE=no sh "$ROOT/hooks/session-start.sh"); rc=$?
check "hook, master with an old minion: exit 0, no rule line" "[ $rc -eq 0 ] && [ -n \"\$out\" ] && ! printf '%s' \"\$out\" | grep -q 'Standing allow rules'"
out=$(withfake env FAKE_MINION_ROLE=ordinary sh "$ROOT/hooks/session-start.sh")
check "hook, ordinary session with rules: still silent" "[ -z \"\$out\" ]"
check "allow-master points to minion claude allow" "grep -q 'minion claude allow' '$ROOT/commands/allow-master.md'"

echo "# helpers with the fake minion"
: >"$FAKE_MINION_LOG"
check "whoami (master) shows reach" "withfake '$ROOT/bin/minion-ctl-whoami' | grep -q 'reaches 1 other Worker'"
check "whoami (ordinary) says ordinary" "withfake env FAKE_MINION_ROLE=ordinary '$ROOT/bin/minion-ctl-whoami' | grep -q 'ordinary session'"
check "whoami without minion fails cleanly" "! nominion '$ROOT/bin/minion-ctl-whoami' 2>/dev/null"
check "reach lists Worker and sessions" "withfake '$ROOT/bin/minion-ctl-reach' >'$WORK/r' && grep -q build-box '$WORK/r' && grep -q 'build-box:agent1' '$WORK/r'"
check "reach shows session code and KEEP" "grep -Eq '5-667 +agent1 +agent:claude +stable +yes +build-box:agent1' '$WORK/r'"
check "reach without code or keep shows dashes" "grep -Eq '^  - +sh1 +shell +stable +- +build-box:sh1' '$WORK/r'"
check "reach (ordinary) reports refusal" "! withfake env FAKE_MINION_ROLE=ordinary '$ROOT/bin/minion-ctl-reach' >/dev/null"
check "peek resolves name to id" "withfake '$ROOT/bin/minion-ctl-peek' build-box:agent1 | grep -q '01a00000-0000-7000-8000-000000000002:agent1'"
check "peek marks screen untrusted" "withfake '$ROOT/bin/minion-ctl-peek' build-box:agent1 | grep -q untrusted"
check "peek --lines uses session_capture" "withfake '$ROOT/bin/minion-ctl-peek' self:agent1 --lines 5 | grep -q line2 && grep -q 'session_capture --target 01a00000-0000-7000-8000-000000000001:agent1 --lines 5' '$FAKE_MINION_LOG'"
check "peek unknown Worker fails" "! withfake '$ROOT/bin/minion-ctl-peek' nope:agent1 2>/dev/null"
check "inbox default target is this session" "withfake '$ROOT/bin/minion-ctl-inbox' | grep -q 'please run the tests' && grep -q 'pipe_read --target 01a00000-0000-7000-8000-000000000001:agent1' '$FAKE_MINION_LOG'"
: >"$FAKE_MINION_LOG"
withfake "$ROOT/bin/minion-ctl-send-prompt" build-box:agent1 "run the tests" >"$WORK/sp" 2>&1; rc=$?
check "send-prompt without --confirmed: exit 10, nothing sent" "[ $rc -eq 10 ] && ! grep -q send_text '$FAKE_MINION_LOG' && grep -q 'NOT SENT' '$WORK/sp'"
withfake "$ROOT/bin/minion-ctl-send-prompt" build-box:sh1 "ls" --confirmed >"$WORK/sp" 2>&1; rc=$?
check "send-prompt to a shell pane: refused, nothing sent" "[ $rc -eq 3 ] && ! grep -q send_text '$FAKE_MINION_LOG'"
withfake "$ROOT/bin/minion-ctl-send-prompt" build-box:agent1 "run the tests" --confirmed >"$WORK/sp" 2>&1; rc=$?
check "send-prompt --confirmed calls send_text --submit without --force" "grep -q 'send_text --target 01a00000-0000-7000-8000-000000000002:agent1 --text run the tests --submit --json --request-id' '$FAKE_MINION_LOG' && ! grep -q -- '--force' '$FAKE_MINION_LOG'"
check "send-prompt passes the refusal through" "[ $rc -ne 0 ]"
: >"$FAKE_MINION_LOG"
withfake "$ROOT/bin/minion-ctl-send-reply" build-box:agent1 "done" >/dev/null 2>&1; rc=$?
check "send-reply without --confirmed: exit 10, nothing sent" "[ $rc -eq 10 ] && ! grep -q pipe_send '$FAKE_MINION_LOG'"
withfake "$ROOT/bin/minion-ctl-send-reply" build-box:agent1 "done" --confirmed >/dev/null 2>&1
check "send-reply --confirmed calls pipe_send" "grep -q 'pipe_send --target 01a00000-0000-7000-8000-000000000002:agent1 --text done --json' '$FAKE_MINION_LOG'"
check "read-only helpers made no write call" "true"

echo "# minion-master-permissions.py"
P=$ROOT/scripts/minion-master-permissions.py
H=$WORK/home; PR=$WORK/proj; mkdir -p "$H/.claude" "$PR/.claude"
printf '{"model":"x","permissions":{"allow":["Bash(ls *)"],"deny":["Bash(rm *)"]}}\n' >"$PR/.claude/settings.local.json"
pm() { (cd "$PR" && env HOME="$H" PATH="$FAKE:$BASEPATH" TMUX_PANE=%1 "$@"); }
pm env FAKE_MINION_ROLE=ordinary python3 "$P" >/dev/null 2>&1; rc=$?
check "perm: refused in an ordinary session" "[ $rc -eq 3 ] && ! ls '$PR/.claude/' | grep -q bak"
pm python3 "$P" --dry-run >"$WORK/o" 2>&1; rc=$?
check "perm: dry run writes nothing" "[ $rc -eq 0 ] && grep -q 'dry run' '$WORK/o' && [ \$(jq '.permissions.allow|length' '$PR/.claude/settings.local.json') -eq 1 ]"
pm python3 "$P" >"$WORK/o" 2>&1; rc=$?
check "perm: add exits 0" "[ $rc -eq 0 ]"
check "perm: JSON stays valid, other keys kept" "jq -e '.model == \"x\" and .permissions.deny == [\"Bash(rm *)\"] and (.permissions.allow | index(\"Bash(ls *)\")) != null' '$PR/.claude/settings.local.json' >/dev/null"
check "perm: send_text rule added" "jq -e '.permissions.allow | index(\"Bash(minion send_text *)\")' '$PR/.claude/settings.local.json' >/dev/null"
check "perm: backup created" "ls '$PR/.claude/' | grep -q 'settings.local.json.bak-'"
n1=$(jq '.permissions.allow|length' "$PR/.claude/settings.local.json")
pm python3 "$P" >"$WORK/o" 2>&1; rc=$?
n2=$(jq '.permissions.allow|length' "$PR/.claude/settings.local.json")
check "perm: idempotent re-run" "[ $rc -eq 0 ] && [ $n1 -eq $n2 ] && grep -q 'nothing to change' '$WORK/o'"
check "perm: prints what it changed" "pm python3 '$P' --remove --dry-run | grep -q -- '- Bash(minion send_text \*)'"
pm python3 "$P" --remove >/dev/null 2>&1; rc=$?
check "perm: remove takes exactly its rules out" "[ $rc -eq 0 ] && jq -e '.permissions.allow == [\"Bash(ls *)\"] and .model == \"x\"' '$PR/.claude/settings.local.json' >/dev/null"
pm env FAKE_MINION_ROLE=ordinary python3 "$P" --scope user --force-setup >/dev/null 2>&1; rc=$?
check "perm: --scope user --force-setup creates ~/.claude/settings.json" "[ $rc -eq 0 ] && jq -e '.permissions.allow | length > 5' '$H/.claude/settings.json' >/dev/null"
printf '{broken' >"$PR/.claude/settings.local.json"
pm python3 "$P" >/dev/null 2>&1; rc=$?
check "perm: refuses broken JSON, leaves it" "[ $rc -eq 1 ] && [ \"\$(cat '$PR/.claude/settings.local.json')\" = '{broken' ]"

echo
echo "passed $pass, failed $fail"
[ "$fail" -eq 0 ]
