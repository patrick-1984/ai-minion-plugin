---
description: List what this session reaches through Minion - the Workers and, for each, the sessions (kind, state, target) - as a table. Read-only.
allowed-tools: Bash(minion-ctl-reach), Bash(minion-ctl-reach *)
---

Run `minion-ctl-reach` (read-only: `minion workers_list`, then `minion sessions_list --hub-worker <id>` per
online Worker) and show the tables to the human.

Then explain briefly:
- The lists show what this session reaches, not the level. View allows reading; Message allows prompts to an
  agent pane (`send_text --submit`, no `--force`); Control allows typing into any pane, keys, `set_task`, `answer`.
  Read first; a write above the level is refused `forbidden` and nothing is sent.
- `KIND agent:*` panes accept prompts (`/minion-control:ask`); `shell` panes run typed text as commands and need
  Control (or a master session) plus the human's explicit go.
- `this Worker (local)` is the own Worker: its sessions are reached locally.
- If workers_list is refused: this session has no grant and no master nomination.
