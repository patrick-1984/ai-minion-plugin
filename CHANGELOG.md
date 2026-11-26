# Changelog

All notable changes of the minion-control plugin. Versions follow semantic versioning; each release is tagged
`v<version>` and listed in the marketplace github.com/patrick-1984/marketplace.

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
