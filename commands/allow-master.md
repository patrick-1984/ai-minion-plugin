---
description: In a Minion master session, add Claude Code allow rules for the minion commands a master needs (dry run first, then for real after the human agrees).
argument-hint: "[--scope project|user] [--remove]"
---

Options from the human: $ARGUMENTS

Why: in a master session the agent runs `minion send_text`, `send_keys`, `session_snapshot` and the like all
the time, and Claude Code asks for each (in auto mode its check can block a reviewed
`minion send_text ... --submit --force` to a shell pane, so the work stops).
`${CLAUDE_PLUGIN_ROOT}/scripts/minion-master-permissions.py` adds allow rules such as
`Bash(minion send_text *)`, `Bash(minion session_snapshot *)` and the minion-control helpers.

These rules WIDEN what the agent may run without asking, including writes into other sessions. They are for
master sessions (or sessions with grants) only; the script refuses elsewhere.

1. Tell the human the above in two or three lines.
2. Run the dry run: `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/minion-master-permissions.py" --dry-run $ARGUMENTS`
   (default scope `project` = `.claude/settings.local.json` of the current directory; `--scope user` =
   `~/.claude/settings.json`). If `${CLAUDE_PLUGIN_ROOT}` is not expanded, find the script with
   `dirname "$(command -v minion-ctl-whoami)"`/../scripts/.
3. Show the human the exact rules and file, and ask for a go. Do not run it for real without that go.
4. After the go, run the same command without `--dry-run`. Report the backup path and how to undo
   (`--remove`, which takes out exactly these rules). Rules take effect in a new or resumed session.
5. Exit 3 means this session is not a master session and holds no grants: stop and say so. Use
   `--force-setup` only if the human explicitly sets this up from outside the master session.
