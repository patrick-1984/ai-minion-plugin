# Changelog

All notable changes of the minion-control plugin. Versions follow semantic versioning; each release is tagged
`v<version>` and listed in the marketplace github.com/patrick-1984/marketplace.

## 0.5.25 - 2027-01-01

Checked against Minion v0.35.48: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.48 updates the Hub only: a small chart of the last three hours
in the accounts table of its Usage page. README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.48.

## 0.5.24 - 2027-01-01

Checked against Minion v0.35.47: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.47 updates the Hub only: the order of two blocks on its Usage
page. README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.47.

## 0.5.23 - 2027-01-01

Checked against Minion v0.35.46: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.45 (Hub only) and v0.35.46 (Hub and Linux Worker): the context
of a managed session is cleared again after its monitoring was taken up again and after a harness update reopened its
conversation. README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.46.

## 0.5.22 - 2026-12-31

Checked against Minion v0.35.44: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.44 updates the Hub only: the list of subscription monitors
dates unchanged limits by the last answer, also when another Worker read them. README compatibility row 0.35.x.
minion-app is pinned to Minion v0.35.44.

## 0.5.21 - 2026-12-31

Checked against Minion v0.35.43: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.43 draws the last three hours of every subscription account
on the Usage overview, and the message that refreshes an allowance works for Claude Team accounts. README
compatibility row 0.35.x. minion-app is pinned to Minion v0.35.43.

## 0.5.20 - 2026-12-30

Checked against Minion v0.35.42: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.42 keeps managed subscription sessions working: they are
followed through a restart, their limits show the latest measurement, `/clear` also reaches a session that reported
nothing for an hour, and more Claude Code and Codex sessions are updated. The display name of a usage account is shared
by everyone who sees the account (`usage_account_set` field `description`). README compatibility row 0.35.x. minion-app
is pinned to Minion v0.35.42.

## 0.5.19 - 2026-12-23

Checked against Minion v0.35.41: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.41 is a Linux Worker release: a managed Claude Code session
typed into a plain shell is restarted for the conversation, model and effort it has now, and a leftover Codex exit
command with a line break is removed. README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.41.

## 0.5.18 - 2026-12-23

Checked against Minion v0.35.40. New for this plugin's recipes: a session that holds a grant to every session of a
Minion Android Worker can use `minion files ls|pull|push --target <worker id>` (its Minion files folder, no session
needed; Receive files or Send files on the grant, Android app and calling Worker on v0.35.40) and `minion apps install`
(Control with Install apps) also when that Worker has no terminal session. No existing command, flag, JSON field or
default op the plugin uses changed. v0.35.40 also updates a managed Claude Code session that was typed into a plain
shell, and removes the Worker's own leftover Codex exit command. README compatibility row 0.35.x. minion-app is
pinned to Minion v0.35.40.

## 0.5.17 - 2026-12-23

Checked against Minion v0.35.39: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.39 is a Hub fix: a person can start a session on a Minion
Android Worker without first allowing hidden sessions in the account settings, so a freshly joined phone or tablet
gets its first session and grants from other Workers have a session to reach. README compatibility row 0.35.x.
minion-app is pinned to Minion v0.35.39.

## 0.5.16 - 2026-12-20

Checked against Minion v0.35.38: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.38 also updates a managed Claude Code session whose
terminal was started fresh, by letting it exit and running the start script's own command with the conversation,
model and effort in the login shell that follows, and leaves a session whose conversation cannot be resumed running.
The skill's note on managed monitor sessions stays accurate. README compatibility row 0.35.x. minion-app is pinned to
Minion v0.35.38.

## 0.5.15 - 2026-12-19

Checked against Minion v0.35.37: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.37 names in monitor Details the exact reason why a managed
Claude Code session without a restart line is not updated by leaving and starting again. The skill's note on managed
monitor sessions stays accurate. README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.37.

## 0.5.14 - 2026-12-19

Checked against Minion v0.35.36: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.36 sends Codex its exit command and Enter apart so the
command is submitted, keeps a Claude Code session's model and effort when it is updated by leaving and starting
again, and keeps a monitor (instead of pausing it) while a restart is not confirmed yet. The skill's note on managed
monitor sessions stays accurate. README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.36.

## 0.5.13 - 2026-12-19

Checked against Minion v0.35.35: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.35 recognises the empty editor of a Codex layout without a
rule under it, updates a managed Claude Code session that shows no restart line by letting it exit and running its
terminal's start command again, accepts the options Claude Code adds to its own command line at a restart, and checks
a restart that could not be confirmed again every 15 minutes instead of pausing the monitor. The skill's note on
managed monitor sessions stays accurate. README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.35.

## 0.5.12 - 2026-12-19

Checked against Minion v0.35.34: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.34 restarts a managed Codex or Claude Code session that was
left alone for an hour after a harness update, makes Claude Code activity reach a Worker enrolled before v0.35.16
again, restarts a Claude Code session into the conversation it holds after a clear, and names in monitor Details what
an installed update's restart waits for. The skill's note on managed monitor sessions stays accurate. README
compatibility row 0.35.x. minion-app is pinned to Minion v0.35.34.

## 0.5.11 - 2026-12-19

Checked against Minion v0.35.33: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.33 names in monitor Details why a managed Codex session
cannot be restarted after a harness update (new monitor API field `update_reason`) and restarts a Codex whose `-c`
options carry values in double quotes, typing such words inside single quotes. The skill's note on managed monitor
sessions stays accurate. README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.33.

## 0.5.10 - 2026-12-19

Checked against Minion v0.35.32: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.32 restarts a managed Codex session that its pane's start
script started fresh (once, without a conversation, before opening a login shell) after a harness update: after Codex
leaves with its quit command, the login shell runs the script's own `codex` command with `resume <conversation>`.
The skill's note on managed monitor sessions stays accurate. README compatibility row 0.35.x. minion-app is pinned to
Minion v0.35.32.

## 0.5.9 - 2026-12-19

Checked against Minion v0.35.31: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.31 relaxes the Worker's checks for restarting managed
Claude Code and Codex sessions after a harness update (packaged settings files, the current Claude Code editor, start
commands that use `command -v` and `env -u`), no longer skips a native Claude Code installation marked as updating or
a scheduled Codex update after a stale daemon record, and restarts a session once its conversation has recent
activity and it has been idle for 2 minutes with nobody typing for 10 minutes. The skill's note on managed monitor
sessions stays accurate. README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.31.

## 0.5.8 - 2026-12-19

Checked against Minion v0.35.30: no command, flag, JSON field or default op of sessions, pipe, grants, files, apps or
`minion claude allow` that the plugin uses changed. v0.35.30 lets a Linux Worker keep Claude Code and Codex current by
itself (scheduled `claude update` and `codex update`, the Hub's Harnesses page and the local switch `harness_updates`)
and restart managed Claude Code and Codex sessions on the new version, resuming the same conversation; guarded input to
a monitored session (usage checks, **Keep context small**, restarts) now also applies to a session with a terminal
attached once nobody has typed in it for 10 minutes. The skill's note on managed monitor sessions stays accurate.
README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.30.

## 0.5.7 - 2026-12-18

Checked against Minion v0.35.8 to v0.35.29 (latest v0.35.29): no command, flag, JSON field or default op of sessions,
pipe, grants, files, apps or `minion claude allow` that the plugin uses changed (`workers_list` gains the optional
`desktop` field and `kind` `desktop`, shown only to the owner's browser session). New text:

- Skill recipe R10, RDP desktops (v0.35.15+): `minion rdp_list`, `rdp_observe`, `rdp_input`, `rdp_clipboard_*` through
  the local Worker; grants to a whole Worker with View or Control and, from v0.35.29, clipboard read and write as
  separate choices; desktop Workers keep their `worker_id` (`rdp_list` rows carry `worker_id` and `worker_name`)
  while `desktop_id` changes per sign-in; two desktop Workers can be driven in parallel; the plugin's MCP server
  offers only `rdp_list` and `rdp_observe` (input and clipboard need `--allow-writes`).
- Refusals: `unsupported_op` naming `rdp_list` means the target is a desktop Worker.
- Managed monitor sessions: **Keep context small** (v0.35.29, on by default) may type `/clear` into an idle managed
  Claude Code session; prompts to such a session must be self-contained, and such a session keeps its task state in
  files.
- Noted: approved Workers report usage metadata and subscription limits by default (v0.35.12).
- README section and compatibility row 0.35.x. minion-app is pinned to Minion v0.35.29.

## 0.5.6 - 2026-12-16

Checked against Minion v0.35.3 to v0.35.7 (latest v0.35.7): no command, flag, JSON field or default op of sessions,
pipe, grants or `minion claude allow` that the plugin uses changed. The Android app-install text is updated:

- `minion apps install` installs a new app or updates one (`--allow-new` is only the older name); `--update-only`,
  `--reinstall`, `--wait` (exit codes), `--sha256`, `--unattended` (dedicated or hands-off device, nobody at the
  device); every install is a job: `minion apps status --id`, `minion apps cancel JOB`; Android's confirmation opens
  by itself or by notification (no "Install <app>" button); the older-CLI `--allow-new` hint.
- `minion files push|ls --target <android-worker-id>` (Worker id alone) addresses an Android Worker's Minion files;
  pushing an identical APK again reuses it, changed bytes get a free name unless `--overwrite`.
- Noted: `minion worker pause-work|resume-work`, `worker_unattended`, `minion device packages`, **Make hands-off**,
  `minion login` (Hub account at once), `minion worker access log --state-dir`.
- README compatibility row 0.35.x. minion-app is pinned to Minion v0.35.7.

## 0.5.5 - 2026-12-15

Checked against Minion v0.35.0: no command, flag, JSON field or default op the plugin uses changed. v0.35.0 shows each
new invitation code as a QR code that the Android app scans, with the approval on the same Hub page; `workers_list`
gains the optional field `invitation_id`. Install and pairing stay in the "minion" plugin. README compatibility row
0.35.x. minion-app is pinned to Minion v0.35.0.

## 0.5.4 - 2026-12-11

Checked against Minion v0.34.1: no command, flag, JSON field or default op the plugin uses changed. v0.34.1 drops the
tables of Minion control and the operations of master sessions, which this plugin never called; the skill's note on
Hubs before v0.34.0 says so. README compatibility row 0.34.x. minion-app is pinned to Minion v0.34.1 (built with Go
1.27.5 and golang.org/x/net 0.64.0, security fixes).

## 0.5.3 - 2026-12-10

Checked against Minion v0.34.0: no command, flag, JSON field or default op the plugin uses changed. v0.34.0 has one
access model: every reach between Workers is a grant. The Hub converted master sessions and their acceptances into
Control grants (with the new **Pipe** box for a master by name, tied to the terminal (Verified) for a session-bound
master). The skill, its references, the commands and the README now describe grants made on **Access > Add access**
(`/access`), the **Pipe** box (only a Control grant from one named session, set by an administrator, decided per
target; it replaces the receiver's `pipe_accept_from` for that target), Verified grants and **Why?** for a whole
Worker; master sessions and **Access > Minion control** are described for Hubs before v0.34.0. README
compatibility row 0.34.x. minion-app is pinned to Minion v0.34.0.

## 0.5.2 - 2026-12-08

Checked against Minion v0.33.2: no command, flag, JSON field or default op the plugin uses changed. minion-app is
pinned to Minion v0.33.2. Its launchers check the kept program against the pinned checksum at every start
(`minion.sum`; a damaged program, or one of another pin or processor, is downloaded again), keep one folder per
version and processor in `~/.minion-claude-app/programs/` and never delete a kept program (another copy of the plugin
may still start it); the Windows launcher publishes a new program under a lock. README and minion-app: Cowork on
this computer is the setup path, Duet is to be confirmed on your PC; the install steps follow the returned state;
approval paths; the Worker fingerprint words to compare with the Hub; every copy of the plugin under one OS user
shares one Worker.

## 0.5.1 - 2026-12-07

Checked against Minion v0.33.1: no command, flag, JSON field or default op the plugin uses changed. v0.33.1 states
exactly when a saved `minion login` applies (no Hub address from `--hub-url`, `MINION_HUB_URL` or `hub_url` in the
configuration file, and no `MINION_API_KEY_FILE`); `references/recipes.md` now says so. README compatibility row
0.33.x. minion-app is pinned to Minion v0.33.1 (see `app/README.md`). README: new section "Use Minion from the Claude
desktop app (Cowork, Duet)" on how to get minion-app in the app.

## 0.5.0 - 2026-12-07

Checked against Minion v0.29.0 to v0.33.0: no command, flag, JSON field or default op the plugin uses changed.
The removed pairing code (`minion worker pair`, `minion worker join`, `--join`) and the new `minion worker up
--new-key` belong to installing and pairing, which the "minion" plugin covers; this plugin never used them.
Added the refusal `caller_proof_required` (and `caller_proof_invalid`, `caller_proof_replayed`) of signed Worker
calls to `skills/minion-control/references/refusals.md`. README compatibility rows 0.29.x to 0.33.x.
minion-app is pinned to Minion v0.33.0 (see `app/README.md`).

## 0.4.2 - 2026-12-06

Checked against Minion v0.28.0 and v0.28.1: no command, flag, JSON field or default op the plugin uses changed.
Self-registration (sign-in, Registration requests) belongs to installing and pairing, which the "minion" plugin
covers. README compatibility row 0.28.x.

This repository now also holds a second plugin, minion-app (`app/`): the Claude desktop app as a Minion Worker of
its own, for Cowork and Duet (see `app/README.md`). It shares nothing with minion-control.

## 0.4.1 - 2026-12-04

Checked against Minion v0.27.0: no command, flag, JSON field or default op the plugin uses changed. Invitation
codes (`minion worker up --server <hub> --code <code>`), the new invitation operations and the withdrawal list
belong to installing and pairing, which the "minion" plugin covers. README compatibility row 0.27.x.

## 0.4.0 - 2026-11-27

For Minion v0.26.0 (one-step, many-to-many grants with file and app boxes) and v0.25.0 (app installs); checked
against v0.24.3 (fixes only, no command the plugin uses changed).

- Skill, `references/files.md`, `requesting-access.md`, `refusals.md`, README and `/minion-control:allow-master`:
  file transfer from a session no longer needs a verified source, `grant_bind` or a prepared terminal. A normal
  grant with the box **Receive files** (`files_pull`) or **Send files** (`files_push`, Control) is enough, saved
  in one step. The agent now asks the owner to "add a grant from <this session> to <target> with Receive files /
  Send files ticked".
- Grants are described as many-to-many: From one session, every shared session of a Worker, or Everyone
  (administrators); To one or several sessions or every shared session of a Worker.
- App installs on Android Workers (new recipe R7 and a section in `references/files.md`): `minion apps install
  --target <android worker> <path in Minion files> [--allow-new]`, `minion apps status`, MCP `app_install` /
  `app_install_status`, the box **Install apps** (`apps_install`, Control), API key action `app_install`, the
  one confirmation on the device for a first install, outcomes and exit codes. Kept sessions and several agents
  are now R8 and R9.
- README: compatibility rows 0.26.x and 0.25.x, 0.24.x row lists v0.24.3. `minion claude allow` default ops
  unchanged (`app_install` is not in them).

## 0.3.1 - 2026-11-27

Checked against Minion v0.24.1 and v0.24.2: no command the plugin uses changed. README compatibility row: Workers reconnect after a standby (`minion worker reconnect`), and `--hub-worker` naming another Worker without a Hub is refused.

## 0.3.0 - 2026-11-27

For Minion v0.24.0 (file transfer, kept sessions); keeps working with older Minion (the new parts are refused
there with `unsupported_op`).

- Skill: file transfer recipe and `references/files.md`: `minion files ls|pull|push`, the MCP tools `file_list`,
  `file_pull`, `file_push`, who has file authority (a Verified session with the grant or acceptance flags
  `files_pull` / `files_push`, API keys with `file_read` / `file_write`), the refusals (`path_outside_root`,
  `path_protected`, `files_disabled`, `files_root_unknown` on Windows Workers, ...), the limits, never putting
  file contents into prompts, and when to ask the owner for which flag.
- Skill: kept sessions (`session_keep_set`, "Keep after restart" in the Hub, `keep` in `sessions_list`).
- Skill: session codes such as `5-667` are targets through the Hub only; inside a session use
  `<worker-id>:<session>`; a standing allow rule refuses a code without a `worker_id`; `target_not_found`.
- `minion-ctl-reach`: CODE and KEEP columns in the session table (tests added).
- Standing allow rules: the default ops of `minion claude allow` are unchanged in v0.24.0 and do not include the
  file tools or `session_keep_set`; README, skill and `/minion-control:allow-master` say how to add them with
  `--ops` and that `minion mcp` refuses them under an allowlist otherwise. The skill's permission section and the
  MCP recipe now describe the plugin's MCP server instead of only the legacy script.
- README: Minion v0.24.0 section, compatibility row 0.24.x.

## 0.2.0 - 2026-11-27

For Minion v0.23.0 standing allow rules; keeps working with Minion v0.22 and older (the new parts switch off).

- MCP server `minion` (`.mcp.json`, tools `mcp__plugin_minion-control_minion__<op>`): `bin/minion-ctl-mcp` runs
  `minion mcp` when minion is on PATH and supports `minion claude`; otherwise it exits 0 at once.
- SessionStart hook: in a session with reach, one or two lines with the targets of the owner's standing allow
  rules (`minion claude status --json`), when there are any.
- `/minion-control:allow-master` points to `minion claude allow` / `status` / `revoke`;
  `scripts/minion-master-permissions.py` is kept as the legacy path for older Minion.
- README: standing allow rules, the MCP server, compatibility row for 0.23.x.

## 0.1.1 - 2026-11-26

Checked against Minion v0.22.0 (client, Hub, Workers): no command or flag changed.

- README compatibility: v0.22.x row; the Worker maps the calling pane only on its own tmux server;
  a reused request id from another caller is a `conflict`; `sessions_list` may carry `instance_id`.

## 0.1.0 - 2026-11-26

First version, checked against Minion v0.21.0 (client and Hub).

- Skill `minion-control`: playbook for a session that operates other Minion sessions (master session, or View,
  Message and Control grants): roles, recipes, refusals, pipe messaging on request, asking for access.
- SessionStart hook: injects a short context only when this session reaches other Workers (a master session or
  grants); silent in every other session, always exits 0, about 0.1 s with a local Worker, at most about 7 s.
- Commands: `/minion-control:whoami`, `reach`, `peek`, `ask`, `inbox`, `reply`, `allow-master`.
- Helpers on PATH (`bin/`, POSIX sh, `--help` each): `minion-ctl-detect`, `-whoami`, `-reach`, `-peek`,
  `-inbox` (read-only), `-send-prompt`, `-send-reply` (write, only with `--confirmed`).
- `scripts/minion-master-permissions.py`: Claude Code allow rules for a master session (dry run, backup,
  idempotent, `--remove`).
- Offline test suite with a fake `minion`; CI workflow; eval cases.
