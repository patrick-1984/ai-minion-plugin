# Asking a person for access

You cannot create, widen or extend access. Tell the human exactly what to set, in the Hub's web UI, signed in
at a browser:

- **A grant**: **Access > Add access** (`/access`; before v0.34.0 **Access > Grants > Add grant**, `/access/grants`),
  saved in one step with one button.
  Decided by the owner of both Workers, or an administrator between Workers of different owners. Say:
  **From** this session (source Worker `<name>`, id `<id>`, session `<this session name>`), **To** target Worker
  `<name>` and session(s) `<name>` (one or several) or "every shared session", level `View` | `Message` |
  `Control`, the boxes the task needs, and for how long (**Until**).
  - View: read screens. Message: prompts to agent panes. Control: also shells, keys, task labels, dialogs.
  - From can also be every shared session of a Worker, or Everyone (administrators only); ask for the narrowest
    that does the task (this one session).
  - The boxes **Receive files from target** (`files_pull`), **Send files to target** (`files_push`, Control) and
    **Install apps** (`apps_install`, Control, Android targets) are all off by default; Control ticks none.
  - **Pipe** (v0.34.0+): only an administrator ticks it, only on a Control grant from one named session that is
    not tied to a terminal. Ask for it only when the task needs `pipe_send`/`pipe_read` to that target.
  - **Verified** (v0.34.0+): "only from the prepared terminal running now" ties the grant to this terminal (a
    prepared Claude Code terminal on Linux); after a restart of the terminal a person ties it again (**Tie**).
- **Broad reach (what a master session was)**: from v0.34.0 ask for a Control grant from this session to every
  shared session of the target Workers (between owners: an administrator). On a Hub before v0.34.0 an
  administrator nominated a **master session** on **Access > Minion control** (`/access/control`) and each target
  Worker had to **accept control from** this Worker; since v0.34.1 that page and its operations are gone.
- **File transfer** (v0.26.0+: an ordinary session, no bind, no prepared terminal, no verified source): ask
  "add a grant from `<this session>` to `<target>` with Receive files / Send files ticked" (only the box the task
  needs; Send files needs Control). An existing grant gets the box with **Edit** on its row. Details:
  [files.md](files.md).
- **App installs** on an Android Worker (v0.25.0+): a Control grant to a session of that Worker with **Install
  apps** ticked (and Send files for copying the APK in). The first install of a new app also needs one press on
  the device.
- **Why is it blocked?** **Access > Why?** (`/access/why`) shows every check for one source and a target session
  or (v0.34.0+) a whole Worker, every blocker and every grant that covers the pair.

A grant belongs to the session **name**: keep working in the same session; a renamed or new session does not
have it. Both Workers and the Hub should run Minion 0.21.0 or newer for grants; a Message grant also needs a
target Worker that announces `send_text.agent_only`.
