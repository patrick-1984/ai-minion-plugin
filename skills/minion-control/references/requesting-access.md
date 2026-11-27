# Asking a person for access

You cannot create, widen or extend access. Tell the human exactly what to set, in the Hub's web UI, signed in
at a browser:

- **A grant** (narrow): **Access > Grants > Add grant** (`/access/grants`), saved in one step with one button.
  Decided by the owner of both Workers, or an administrator between Workers of different owners. Say:
  **From** this session (source Worker `<name>`, id `<id>`, session `<this session name>`), **To** target Worker
  `<name>` and session(s) `<name>` (one or several) or "every shared session", level `View` | `Message` |
  `Control`, the boxes the task needs, and for how long (**Until**).
  - View: read screens. Message: prompts to agent panes. Control: also shells, keys, task labels, dialogs.
  - From can also be every shared session of a Worker, or Everyone (administrators only); ask for the narrowest
    that does the task (this one session).
  - The boxes **Receive files from target** (`files_pull`), **Send files to target** (`files_push`, Control) and
    **Install apps** (`apps_install`, Control, Android targets) are all off by default; Control ticks none.
- **A master session** (broad): an administrator on **Access > Minion control** (`/access/control`) nominates
  this session on this Worker, and each target Worker must be minion-managed and **accept control from** this
  Worker. For a verified (session-bound) master in a Claude Code terminal, see `minion master claude --help`.
- **File transfer** (v0.26.0+: an ordinary session, no bind, no prepared terminal, no verified source): ask
  "add a grant from `<this session>` to `<target>` with Receive files / Send files ticked" (only the box the task
  needs; Send files needs Control). An existing grant gets the box with **Edit** on its row. Details:
  [files.md](files.md).
- **App installs** on an Android Worker (v0.25.0+): a Control grant to a session of that Worker with **Install
  apps** ticked (and Send files for copying the APK in). The first install of a new app also needs one press on
  the device.
- **Why is it blocked?** **Access > Why?** (`/access/why`) shows every check for one source and target.

A grant belongs to the session **name**: keep working in the same session; a renamed or new session does not
have it. Both Workers and the Hub should run Minion 0.21.0 or newer for grants; a Message grant also needs a
target Worker that announces `send_text.agent_only`.
