# minion-app

A Claude plugin that makes the Claude desktop app on Windows or macOS a [Minion](https://github.com/patrick-1984/ai-minion)
Worker of its own, so that Cowork and Duet on that computer (and Claude Code there) can list, read and prompt
your Minion terminal and agent sessions. The Minion Hub decides every call by the grants it gives this app's
Worker. Guide: [Claude desktop app](https://github.com/patrick-1984/ai-minion/blob/main/docs/guides/claude-desktop.md).

## Install

1. In the Claude app: **Customize > Plugins > Add > Add marketplace** `patrick-1984/marketplace`, then install
   **minion-app** (Claude Code: `claude plugin install minion-app@patrick-1984`).
2. Give the Hub address: `~/.minion-claude-app/config.json` (`%USERPROFILE%\.minion-claude-app\config.json`)
   with `{"server": "https://hub.example.com"}`. Where the app offers **Configure** for the plugin, its option
   `hub_url` does the same.
3. Quit and reopen the app, ask "Show the Minion status", and admit the Worker in the Hub under
   **Workers > Pairing requests** after comparing its six words. Then grant it what it may reach.

## How it starts

The plugin holds no program. Its server is a small bundle (`minion-app.mcpb`, packed from `bundle/`) with one
launcher per system: `server/launch.sh` (macOS) and `server/launch.cmd` with `server/fetch.ps1` (Windows). At the
first start the launcher downloads the `minion` release archive of the pinned Minion version (`server/VERSION`)
from the GitHub release page and runs it only when its SHA-256 equals the line in `server/checksums.txt`, the
release's checksum list, copied here after its cosign signature was verified (`tools/pin-release.sh`). The
program is kept in `~/.minion-claude-app/program/<version>/`, next to the Worker's key, so later starts need no
network. Then it runs `minion mcp --allow-writes` as the Worker of this app installation.

## Data

What a tool returns (the screen of a session the Hub lets this app read) goes to Anthropic with the conversation.
The Worker connects only to your Hub; nothing listens for the internet. The plugin sends nothing else.

## Maintain

For each Minion release: `sh app/tools/pin-release.sh X.Y.Z`, `sh app/tests/run.sh`, commit, tag the repository,
update the marketplace entry (a `git-subdir` source, `path` `app`). `python3 app/tools/pack.py` repacks the bundle
after any change in `bundle/`; the tests fail when the packed bundle and `bundle/` differ.
