# More recipes

All commands use only flags of the released CLI (check with `minion <op> --help`). Replace `<id>` with the
Worker id from `minion-ctl-reach`.

## Set a task label (Control or master)

```sh
minion set_task --target <id>:<session> --task 'run the test suite' --json
```

A short label the Hub shows next to the session; use it to mark what you asked that session to do.

## Wait for an agent to finish

There is no "wait until idle" call for screens. Poll slowly and look at `.pane.state`:

```sh
minion session_snapshot --target <id>:<session> --json | jq -r '.pane.state'   # busy | stable | ...
```

Ask the agent to end its answer with a marker ("RESULT:") and look for it in
`.screen.lines` or in `minion session_capture --target <id>:<session> --lines 200`.

## A prompt went to a busy agent (outcome partial, reason busy)

The text sits in the input line, Enter was not pressed. Do not send it again. When `.pane.state` is no longer
`busy`, read the screen; if the text is still in the input line and the human agreed to that send:
`minion send_keys --target <id>:<session> --keys Enter --json` (needs Control or master; with a Message grant
ask the human to press Enter).

## Outcome unknown and request ids

`minion-ctl-send-prompt` generates a UUIDv7 and prints it. After exit 4 with `unknown`:

```sh
minion-ctl-peek <w>:<s>                                  # was it applied?
minion-ctl-send-prompt <w>:<s> "<same prompt>" --confirmed --request-id <the printed id>   # repeat on purpose
```

The same request id within 10 minutes is answered from the target's cache and never delivers twice.

## The MCP server

The plugin does not register an MCP server (it would appear in every session). For a master session,
register it yourself, read-only first:

```sh
claude mcp add minion -- minion mcp                         # listing, snapshot, capture, pipe read
claude mcp add minion-rw -- minion mcp --allow-writes       # adds session_create, send_text, send_keys, set_task, answer, pipe_send
```

The tools take `target` as `worker_id` + `session_name`; `sessions_list` lists the Worker named by
`minion mcp --hub-worker <id>`.

## From outside a session: the Hub API with a key

With `MINION_HUB_URL` and `MINION_API_KEY_FILE` set, the same commands go to the Hub with that key, and the
session's grants and master nomination play no part (the key's scope decides). The human creates the key in the
Hub (API keys). Never print or paste the key.

## Administration you cannot do from a session

`control_check`, `access_explain`, `grant_list`, `hub_diagnostics` and the grant and control operations are not
forwarded by a Worker; they need a Hub key or a person in the browser. Point the human to **Access > Why?**.
