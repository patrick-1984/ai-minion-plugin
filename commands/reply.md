---
description: Send a pipe message (pipe_send) to an agent in a Minion session, after a preview and the human's go.
argument-hint: "<worker>:<session> \"<text>\""
---

Request from the human: $ARGUMENTS

This WRITES (the text is pasted into the target agent's input and Enter is pressed).

1. Parse the target and the text; ask if missing. No secrets in the text. At most 8 KiB.
2. Preview: `minion-ctl-send-reply <worker>:<session> "<text>"` without `--confirmed` (shows the target's
   screen, sends nothing, exit 10).
3. Show the human the target and the exact text and ask for a go, unless the human's own message already asked
   for exactly this.
4. After the go: `minion-ctl-send-reply <worker>:<session> "<text>" --confirmed`.
5. Report the outcome. `pipe_origin_refused`: the receiving Worker does not accept messages from this Worker
   (its local `pipe_accept_from`) and no grant with the **Pipe** box (Minion v0.34.0+, set by an administrator)
   covers that target. `unknown`: check
   `/minion-control:inbox <worker>:<session>` before repeating, then repeat only with the same `--request-id`.
