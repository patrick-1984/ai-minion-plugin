---
description: Show the Minion role of this session - Worker, session name, Hub, and whether it reaches other Workers (master session or grants). Read-only.
allowed-tools: Bash(minion-ctl-whoami), Bash(minion-ctl-whoami *)
---

Run `minion-ctl-whoami` (read-only; it is on PATH while the minion-control plugin is enabled) and report its
output to the human in a few lines: the local Worker and its id, this tmux session, the Hub, and the role.

- `reaches N other Worker(s)`: this session holds grants or is a master session. The Hub does not tell a
  session which one or at what level; a person sees that in the Hub under **Access** (`/access`). Offer
  `/minion-control:reach` next.
- `ordinary session`: it reaches only the sessions of its own Worker. Access to other Workers is decided by a
  person in the Hub (**Access > Add access**, `/access`; before Minion v0.34.0 also **Access > Minion control**
  for a master session); you cannot request or create it yourself.
- `minion is not installed` or no Worker: the "minion" plugin (`/minion:setup`) covers installing and pairing.
