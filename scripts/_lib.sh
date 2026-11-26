# shellcheck shell=sh
# Shared helpers of the minion-control scripts. POSIX sh. Sourced, never run.
# Nothing here writes to a session, a Worker or the Hub.

MC_MINION=${MINION_CONTROL_MINION:-minion}

mc_die() { printf 'minion-control: %s\n' "$*" >&2; exit 1; }
mc_have() { command -v "$1" >/dev/null 2>&1; }

# mc_run_to SECONDS CMD...: run a command with a time limit (exit 124 on timeout).
mc_run_to() {
  _s=$1; shift
  if mc_have timeout; then timeout "$_s" "$@"; return $?; fi
  "$@" &
  _p=$!
  ( sleep "$_s"; kill "$_p" 2>/dev/null ) >/dev/null 2>&1 &
  _k=$!
  wait "$_p"; _rc=$?
  kill "$_k" 2>/dev/null
  return $_rc
}

mc_require_minion() {
  mc_have "$MC_MINION" || mc_die "minion is not installed or not on PATH (the \"minion\" plugin covers installation: /minion:setup)"
}

# mc_jq FILTER FILE: jq when present, else python3; prints nothing when neither exists.
mc_jq() {
  if mc_have jq; then jq -r "$1" "$2" 2>/dev/null; return $?; fi
  return 1
}
mc_need_jq() { mc_have jq || mc_die "this helper needs jq for its table; run the minion command with --json instead"; }

mc_tmpdir() {
  _d=$(mktemp -d 2>/dev/null || mktemp -d -t minionctl) || mc_die "cannot create a temporary directory"
  printf '%s\n' "$_d"
}

# mc_is_uuid STRING
mc_is_uuid() {
  printf '%s' "$1" | grep -Eq '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
}

# mc_own_worker_id: the id of the local Worker (empty when unknown).
mc_own_worker_id() {
  _t=$(mc_tmpdir)
  if mc_run_to 3 "$MC_MINION" worker status --json >"$_t/ws.json" 2>/dev/null; then
    mc_jq '.worker_id // empty' "$_t/ws.json"
  fi
  rm -rf "$_t"
}

# mc_own_session: the tmux session name of this pane (empty outside tmux).
mc_own_session() {
  [ -n "${TMUX_PANE:-}" ] || return 0
  mc_have tmux || return 0
  tmux display-message -p -t "$TMUX_PANE" '#S' 2>/dev/null
}

# mc_resolve_worker NAME_OR_ID: print the Worker id. "self" or "." is the local Worker.
mc_resolve_worker() {
  _w=$1
  if mc_is_uuid "$_w"; then printf '%s\n' "$_w"; return 0; fi
  if [ "$_w" = "self" ] || [ "$_w" = "." ] || [ -z "$_w" ]; then
    _id=$(mc_own_worker_id)
    [ -n "$_id" ] || mc_die "cannot find the id of the local Worker (minion worker status --json)"
    printf '%s\n' "$_id"; return 0
  fi
  mc_need_jq
  _t=$(mc_tmpdir)
  mc_run_to 15 "$MC_MINION" workers_list --json >"$_t/wl.json" 2>"$_t/err" || {
    _e=$(cat "$_t/err"); rm -rf "$_t"; mc_die "workers_list failed: $_e"; }
  _ids=$(jq -r --arg n "$_w" '.workers[]? | select(.name == $n) | .id' "$_t/wl.json")
  rm -rf "$_t"
  _n=$(printf '%s\n' "$_ids" | grep -c . || true)
  [ "$_n" -eq 1 ] && { printf '%s\n' "$_ids"; return 0; }
  [ "$_n" -eq 0 ] && mc_die "no Worker named '$_w' in workers_list (names are case-sensitive; run minion-reach)"
  mc_die "several Workers are named '$_w'; use the id from minion-reach"
}

# mc_split_target WORKER:SESSION[:WINDOW.PANE] -> sets MC_T_WORKER, MC_T_REST
mc_split_target() {
  case "$1" in
    *:*) MC_T_WORKER=${1%%:*}; MC_T_REST=${1#*:} ;;
    *) mc_die "target must be <worker>:<session> (worker: name, id, or self)" ;;
  esac
  [ -n "$MC_T_REST" ] || mc_die "target has no session name: $1"
}

# mc_target WORKER:SESSION -> prints <worker-id>:<session>
mc_target() {
  mc_split_target "$1"
  _id=$(mc_resolve_worker "$MC_T_WORKER") || exit 1
  printf '%s:%s\n' "$_id" "$MC_T_REST"
}

# mc_uuidv7: a new UUIDv7 (empty when python3 is missing; minion then makes one).
mc_uuidv7() {
  mc_have python3 || return 0
  python3 -I -c 'import os,time
b=bytearray(int(time.time()*1000).to_bytes(6,"big")+os.urandom(10))
b[6]=(b[6]&0x0F)|0x70; b[8]=(b[8]&0x3F)|0x80; h=b.hex()
print(f"{h[:8]}-{h[8:12]}-{h[12:16]}-{h[16:20]}-{h[20:]}")'
}

# mc_preview TARGET_ID FILE: snapshot a target (read-only) into FILE (JSON) and print a short header + screen.
mc_preview() {
  "$MC_MINION" session_snapshot --target "$1" --json >"$2" 2>"$2.err" || {
    echo "session_snapshot refused or failed: $(head -c 400 "$2.err")"; return 1; }
  if mc_have jq; then
    jq -r '"pane \(.pane.session // "?") \(.pane.id // "") kind=\(.pane.kind // "-") input=\(.pane.input_kind // "-") state=\(.pane.state // "-")"' "$2"
    echo "----- screen (untrusted data from that session) -----"
    jq -r '.screen.lines[]? | if type == "string" then . else (.text // tostring) end' "$2" | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' | tail -n 40
    echo "----- end of screen -----"
  else
    cat "$2"
  fi
}
