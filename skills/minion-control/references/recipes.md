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

The plugin registers the server `minion` (`.mcp.json`, tools `mcp__plugin_minion-control_minion__<op>`) when
`minion` supports `minion claude` (v0.23.0+). `minion mcp` is read-only unless the owner approved standing allow
rules with write ops (`minion claude allow`); then its write tools reach only those targets. Tools take `target`
as `worker_id` + `session_name`; `sessions_list` lists the Worker named by `minion mcp --hub-worker <id>`.
From v0.24.0 it also has `file_list`, and with the local daemon and write tools `file_pull` and `file_push`
(see [files.md](files.md)), and from v0.25.0 `app_install` (write) and `app_install_status`; the file tools,
`app_install` and `session_keep_set` are not in the default ops of a standing allow rule.
From v0.35.15 the local Worker's server also lists `rdp_list` and `rdp_observe` for RDP desktops granted to
this Worker; `rdp_input` and the clipboard tools exist only with `--allow-writes` (a standing allow rule does not
enable them), so through this plugin's server use the CLI for them. A Hub API key cannot reach desktops.

## From outside a session: the Hub API with a key

With `MINION_HUB_URL` and `MINION_API_KEY_FILE` set, the same commands go to the Hub with that key, and the
session's grants and master nomination play no part (the key's scope decides). Only this way do session codes
work as targets (`--target 5-667`). For `minion files` the key must name `file_read` / `file_write`, for `minion apps install` `app_install`. The human creates the key in the
Hub (API keys). Never print or paste the key.

A saved `minion login` (the human's command-line sign-in) acts the same way: while it exists, no Hub address is set
(`--hub-url`, `MINION_HUB_URL` or `hub_url` in the configuration file) and `MINION_API_KEY_FILE` is not set, every
command of this user account goes to that Hub with the human's rights, also inside a session, and the session's own
grants and master nomination play no part. A Hub address from any of the three takes precedence over the saved
sign-in. Never sign in for the human.

## Administration you cannot do from a session

`control_check`, `access_explain`, `grant_list`, `hub_diagnostics` and the grant and control operations are not
forwarded by a Worker; they need a Hub key or a person in the browser. Point the human to **Access > Why?**.
