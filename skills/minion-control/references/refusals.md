# Refusals and outcomes: full table

Every write prints an outcome; `--json` gives `outcome`, `reason`, `forceable`, `warnings` and a `note` (what
stopped it, why, how to send anyway). Exit status of a write: 0 delivered, 3 failed_not_sent, 4 partial or
unknown, 1 error (a refusal by the Hub is an error), 2 usage.

| Answer | Meaning | What you do |
|---|---|---|
| `not_found` | This session holds nothing on that target now: no grant covers it, it expired, was revoked or is suspended, (before v0.34.0) the target does not accept control from your Worker, or the id/name is wrong. The Hub does not say which, nor whether the target exists. | Compare with `minion-ctl-reach`. Then ask the human (Hub: **Access > Why?**). |
| `forbidden` "not allowed" | You reach the target, but not for this operation: typing with View; `send_keys`, `set_task`, `answer` or a shell pane with Message; a file transfer or app install without the box (Receive files, Send files, Install apps) on the grant. With no grant and no nomination at all, every call to another Worker is `forbidden`. | Nothing was sent. Ask for a higher level or the box, naming source session, target, level and box (one step on Add grant or Edit). |
| `forbidden` "a Message grant sends prompts only" | `send_text --force` on a Message grant. | Send without `--force`, or ask for Control. |
| `invalid_argument` "a Message grant sends submitted prompts only: set submit" | `send_text` without `--submit` on a Message grant. | Add `--submit`. |
| `forbidden` "the grant was removed or changed" | The grant changed between your call and delivery. Nothing written. | Report; do not retry in a loop. |
| `unsupported_op` | The target Worker is too old to deliver an agent-only prompt (feature `send_text.agent_only`). Nothing sent. | Ask the human to update that Worker. Do not try another way in. |
| `unsupported_op` naming `rdp_list` (v0.35.29) | The target is a desktop Worker (a saved RDP desktop): no sessions, no Worker operations. Nothing sent. | Use `rdp_list` and the `rdp_*` commands (SKILL.md R10), if the desktop is granted to this Worker. |
| Message prompt to a non-agent pane | Refused by the target Worker, not forceable; the `note` says why. | Choose an agent pane, or ask for Control and the human's go for a shell command. |
| `shell_pane` (forceable) | The pane runs a plain shell: text would run as a command. | Only with Control/master, after reading the screen and the human asked for that command: repeat with `--force`. |
| `busy` / `partial` with warning `session_busy` | The agent is in a turn: the text was typed, Enter was not pressed (a permission prompt could open). | Do NOT send again (double typing). When the agent is ready, check its input line and press Enter (`send_keys --keys Enter`, Control) or ask the human. |
| `failed_not_sent` reason `busy` (multi-line to a busy non-agent program) | Nothing typed. | Send when the session is idle. |
| `unknown`, warning `hub_call_lost` | The connection ended before the answer: it may have been applied. | Read the screen first. Repeat only on purpose with the same `--request-id` (never applied twice within 10 minutes). |
| `rate_limited` | Too many forwarded calls (a Worker gets about 8 in flight, 16 open streams; the pipe has its own limits and daily budget). | Slow down (20-60 s between polls); retry later once. |
| `target_not_found` | A session code (`5-667`) that is unknown, not visible to you, or used without a Hub. | Use `<worker-id>:<session>` from `minion-ctl-reach`. |
| File transfer refusals (`files_disabled`, `files_root_unknown`, `path_outside_root`, `path_protected`, ...) and app install outcomes (`refused`, `needs_confirmation_on_device`) | See [files.md](files.md). | Nothing published or installed. |
| `not_shared` | The target session is not shared by its Worker. | A grant and `--force` never override it. Ask the human to share it in the Hub. |
| `worker_offline` | The target Worker is not connected. | Report; try later. |
| preview-only Worker | The target Worker only shows screens. | No writes there; report. |
| `pipe_origin_refused` | The receiving Worker's `pipe_accept_from` does not accept your Worker, and no grant with the **Pipe** box (v0.34.0+) covers this target. | Report. Someone on that Worker can change `pipe_accept_from`, or an administrator can tick **Pipe** on a Control grant from this session. |
| `pane_changed` / `dialog_changed` (answer) | The dialog is not the one you reviewed. Nothing sent. | Read again; `--force` does not override it. |
| `caller_proof_required` "update the calling Worker" (also `caller_proof_invalid`, `caller_proof_replayed`) | Minion v0.33.0+: a call from one Worker to another (or itself) is relayed and accepted only with the signature of the calling Worker (v0.32.0+). Your own Worker is older than v0.32.0, or the Hub is older than v0.32.0. Nothing sent. | Report; the human updates the calling Worker (and the Hub first). Do not look for another route. |
| Worker older than the client | "update and restart the Worker" (exit 1, before anything is sent). | Report. |

A grant can end at any moment (revoked, expired, session renamed or ended, sharing stopped, owner change,
suspension). Your next call is refused: report it, keep working in the same session name, and do not look for
another route.
