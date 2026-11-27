---
description: Let this master session use Minion on owner-chosen targets without a prompt per command (points the human to "minion claude allow"; the old Bash-rule script is kept for Minion before v0.23.0).
argument-hint: "[--worker <id>] [--session <name>]"
---

Options from the human: $ARGUMENTS

Why: in a master session the agent sends `send_text`, `send_keys`, `session_snapshot` and the like all the
time, and Claude Code asks for each (in auto mode its classifier can block a reviewed send to a shell pane,
so the work stops).

## Minion v0.23.0 or later (`minion claude --help` works)

The owner grants a **standing allow rule** once, in a terminal of their own (it refuses to run inside Claude
Code, so you cannot run it for them):

    minion claude allow --worker <worker-id> [--session <name>]...

It shows exactly what it adds, asks for confirmation, writes `mcp__minion__<op>` and
`mcp__plugin_minion-control_minion__<op>` entries to `~/.claude/settings.json` (user scope only) and records
the targets in the Minion allowlist. The plugin's MCP server "minion" then runs those tools without a prompt,
on those targets only; a write to any other target is refused before it is sent. `minion claude status`
lists the rules, `minion claude revoke <id>|--all` removes them at once, and the Hub audit names the rule of
every write.

Default ops (unchanged up to Minion v0.26.0): `send_text`, `send_keys`, `answer`, `session_snapshot`,
`session_capture`, `sessions_list`, `workers_list`, `pipe_send`, `pipe_read`. File transfer (`file_list`,
`file_pull`, `file_push`), app installs (`app_install`, `app_install_status`) and `session_keep_set` are not in it. Only if the human wants this session to move
files without a prompt, add them explicitly, for example
`--ops send_text,send_keys,answer,session_snapshot,session_capture,sessions_list,workers_list,pipe_send,pipe_read,file_list,file_pull`
(the command warns for each non-default op; add `file_push` or `app_install` only when pushing or installing is
wanted). This does not give file or install authority: the Hub still needs a grant (or master acceptance) with the
box Receive files (`files_pull`), Send files (`files_push`) or Install apps (`apps_install`) ticked. Name
targets by Worker id and session name: a session code such as `5-667` is not a rule target.

1. Run `minion claude status` and tell the human what is already allowed.
2. Find the Worker id(s) the human means (`minion workers_list --json`, or `/minion-control:reach`).
3. Give the human the exact command to run themselves, with those ids and sessions, and say in two lines what
   it allows (Claude Code types into those sessions without asking) and how to revoke it.
4. After they ran it: a new or resumed session (or `/mcp`) offers the write tools.

## Older Minion (legacy)

`${CLAUDE_PLUGIN_ROOT}/scripts/minion-master-permissions.py` adds Bash allow rules such as
`Bash(minion send_text *)`. These rules WIDEN what the agent may run without asking, on every target, and are
not limited by Minion. They are for master sessions (or sessions with grants) only; the script refuses
elsewhere.

1. Tell the human the above in two or three lines, and that updating Minion gives the narrower rule.
2. Run the dry run: `python3 "${CLAUDE_PLUGIN_ROOT}/scripts/minion-master-permissions.py" --dry-run`
   (default scope `project` = `.claude/settings.local.json` of the current directory; `--scope user` =
   `~/.claude/settings.json`).
3. Show the human the exact rules and file, and ask for a go. Do not run it for real without that go.
4. After the go, run the same command without `--dry-run`. Report the backup path and how to undo
   (`--remove`). Exit 3 means this session is not a master session and holds no grants: stop and say so.
