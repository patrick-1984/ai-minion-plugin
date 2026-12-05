# AGENTS.md: maintaining minion-control

This repository is the Claude Code plugin `minion-control` (github.com/patrick-1984/ai-minion-plugin), listed in
the marketplace github.com/patrick-1984/marketplace with a `url` source and a `ref` tag, like the web-blink entry.
It complements the in-repo plugin `plugins/minion/` of github.com/patrick-1984/ai-minion and must not duplicate
its install and pairing guide.

## Rule: every Minion release checks and updates this plugin

For each new Minion release (tag `vX.Y.Z` of patrick-1984/ai-minion):

1. Read what changed: the release notes, `minion llm-help` (`internal/llmguide/guide.md`), `docs/guides/access.md`,
   `minion-control.md`, `session-control.md`, `pipe.md`, `api-keys-and-mcp.md`, `file-transfer.md`,
   `claude-code-standing-allow.md` (and the default ops of `minion claude allow` in `internal/cli/claude_allow.go`).
2. Compare commands and flags: for every `minion <op>` used in `bin/`, `commands/`, `skills/` and
   `scripts/minion-master-permissions.py`, run `minion <op> --help` of the new release and check every flag
   (`--target`, `--hub-worker`, `--text`, `--submit`, `--request-id`, `--force`, `--lines`, `--after-turn-id`,
   `--limit`, `--timeout-ms`, `--task`, `--keys`, `--choice`, `--expect`, `--json`). Check the JSON fields the
   helpers read (`worker status`: `worker_id`, `name`, `mode`, `paired`, `hub_url`, `connection.live`;
   `workers_list`: `workers[].id/name/online/build`; `sessions_list`: `sessions[].name/pane.kind/pane.state`;
   `session_snapshot`: `pane`, `screen.lines`; `pipe_read`: `turns[]`, `withheld`, `reason`, `notice`).
   Update `tests/fake-bin/minion` when a shape changes.
3. Update refusals, levels and rules in `skills/minion-control/` to the new release; keep the README
   compatibility table current.
4. Run `sh tests/run.sh` and `claude plugin validate .`; run the helpers read-only against a real Worker.
5. Bump the version in `.claude-plugin/plugin.json`, add a `CHANGELOG.md` entry, commit, tag `v<version>`,
   publish the release.
6. Update the marketplace entry (`ref` and `version`) in patrick-1984/marketplace.

No change needed? Still record it: a CHANGELOG line "checked against Minion vX.Y.Z" in the next release.

## The second plugin: minion-app (`app/`)

`app/` is a separate plugin, `minion-app` (the Claude desktop app as a Minion Worker of its own, for Cowork and
Duet), listed in the marketplace with a `git-subdir` source (`path` `app`). It shares nothing with minion-control:
the invariants below are minion-control's. Its own rules:

- For each Minion release: `sh app/tools/pin-release.sh X.Y.Z` (cosign-verifies the release's `checksums.txt`
  and pins it), `sh app/tests/run.sh` and `sh app/tests/run.sh --pinned` (also run on tags), and the Windows
  test `app/tests/fetch-test.ps1` in CI; the plugin version is the pinned Minion version.
- No binary and no top-level `bin/` in `app/`; `minion-app.mcpb` is always a fresh pack of `app/bundle/`
  (`python3 app/tools/pack.py`).
- The launchers run a program only when its archive matches the pinned checksum, write only into
  `~/.minion-claude-app/program/`, and print nothing but the server's protocol on stdout.

## Invariants (do not break)

- Ordinary sessions get nothing: the SessionStart hook prints only when this session reaches other Workers
  (`minion-ctl-detect` `reach=yes`). Nothing auto-loaded (hook output, command and skill descriptions,
  manifest) tells an agent that it is or may be observed or controlled. The skill description triggers on
  operating OTHER sessions, never on pipe/inbox wording. `tests/run.sh` checks this.
- The hook never blocks, never fails (exit 0), never prints secrets or fingerprints, and calls only
  `minion version`, `minion worker status --json` and `minion workers_list --json` with short timeouts.
- Helpers are POSIX sh with `--help`, read-only unless the name contains `send`; the send helpers write only
  with `--confirmed` and never pass `--force`.
- The only MCP server is `minion` (`.mcp.json`) through `bin/minion-ctl-mcp`, which exits 0 at once when
  minion is missing or too old; it never adds `--allow-writes`.
- `minion-master-permissions.py` refuses outside a session with reach, keeps a backup, is idempotent and
  `--remove` takes out exactly its own rules.
- English only. Tests run offline with the fake `minion` and never call a real Worker.
