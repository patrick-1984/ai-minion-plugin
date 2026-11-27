# Asking a person for access

You cannot create, widen or extend access. Tell the human exactly what to set, in the Hub's web UI, signed in
at a browser:

- **A grant** (narrow): **Access > Grants > Add grant** (`/access/grants`). Decided by the owner of both Workers,
  or an administrator between Workers of different owners. Say:
  source Worker `<name>` (id `<id>`), source session `<this session name>`, target Worker `<name>`, target
  session `<name>` or "every shared session", level `View` | `Message` | `Control`, and for how long.
  - View: read screens. Message: prompts to agent panes. Control: also shells, keys, task labels, dialogs.
- **A master session** (broad): an administrator on **Access > Minion control** (`/access/control`) nominates
  this session on this Worker, and each target Worker must be minion-managed and **accept control from** this
  Worker. For a verified (session-bound) master in a Claude Code terminal, see `minion master claude --help`.
- **File transfer** (v0.24.0+): the source session must be Verified (a prepared Claude Code terminal,
  `exec minion master claude`, bound as master or with its grant bound to it, `grant_bind`), and the grant or
  master acceptance needs **files_pull** (list and pull, View or higher) or **files_push** (push, Control). Both
  are off by default; ask only for the one the task needs. Details: [files.md](files.md).
- **Why is it blocked?** **Access > Why?** (`/access/why`) shows every check for one source and target.

A grant belongs to the session **name**: keep working in the same session; a renamed or new session does not
have it. Both Workers and the Hub should run Minion 0.21.0 or newer for grants; a Message grant also needs a
target Worker that announces `send_text.agent_only`.
