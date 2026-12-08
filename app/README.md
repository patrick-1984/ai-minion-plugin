# minion-app

A Claude plugin that makes the Claude desktop app on Windows or macOS a [Minion](https://github.com/patrick-1984/ai-minion)
Worker of its own, so that Cowork on that computer (and Claude Code there) can list, read and prompt your Minion
terminal and agent sessions. Duet is to be confirmed on your PC: [Check it with
Duet](https://github.com/patrick-1984/ai-minion/blob/main/docs/guides/claude-desktop.md#check-it-with-duet). The
Minion Hub decides every call by the grants it gives this app's Worker. Guide: [Claude desktop
app](https://github.com/patrick-1984/ai-minion/blob/main/docs/guides/claude-desktop.md).

## Install

1. In the Claude app: **Customize > Plugins > Add > Add marketplace** `patrick-1984/marketplace`, then install
   **minion-app** (Claude Code: `claude plugin install minion-app@patrick-1984`).
2. In Cowork on that computer: "Connect Minion to my Hub https://hub.example.com". Claude calls the tool
   `minion_connect` once; it keeps the address in `~/.minion-claude-app/config.json` and answers with a status whose
   state says what comes next (`starting`: ask for the status again after a few seconds).
3. `sign_in`: open the sign-in address only when it is an HTTPS address, and sign in; otherwise follow the status's
   next step and detail. With a code, check that the page shows it; without one, the address is a page of the Hub:
   use a browser that reaches the Hub and trusts its certificate.
4. After you signed in, ask for the status again: it shows your account and a confirmation code. Every answer also
   shows the Worker fingerprint (six words), which the Hub's registration request shows too: compare them there. Approve it yourself on the Hub's
   registration page with that code if your Hub user is linked to the account you signed in with, or have an
   administrator approve it under **Registration requests** after checking the code and the owner (for an account
   without a linked Hub user the administrator chooses the user who should own the Worker, else becomes its owner);
   then grant it what it may reach.

Every copy of the plugin under one OS user uses the same state folder `~/.minion-claude-app` and so the same Worker:
grants from "Every shared session on a Worker" = this Worker apply to all of them, a grant from one `app-...`
session only to that session.

## How it starts

The plugin holds no program. Its server is a small bundle (`minion-app.mcpb`, packed from `bundle/`) with one
launcher per system: `server/launch.sh` (macOS) and `server/launch.cmd` with `server/fetch.ps1` (Windows). At the
first start the launcher downloads the `minion` release archive of the pinned Minion version (`server/VERSION`)
from the GitHub release page and runs it only when its SHA-256 equals the line in `server/checksums.txt`, the
release's checksum list, copied here after its cosign signature was verified (`tools/pin-release.sh`). The
program is kept in `~/.minion-claude-app/programs/<version>-<arch>/`, next to the Worker's key, so later starts need
no network; `minion.sum` there records the pinned archive checksum and the program's own, and every start checks
it (a damaged program, or one of another pin, is downloaded again). No launcher deletes a kept program: another
copy of the plugin may still start it. Then it runs `minion mcp --allow-writes` as the Worker of this app installation.

## Data

What a tool returns (the screen of a session the Hub lets this app read) goes to Anthropic with the conversation.
The Worker connects only to your Hub; nothing listens for the internet. The plugin sends nothing else.

## Maintain

For each Minion release: `sh app/tools/pin-release.sh X.Y.Z`, `sh app/tests/run.sh`, commit, tag the repository,
update the marketplace entry (a `git-subdir` source, `path` `app`, `ref` the tag and `sha` its commit). `python3 app/tools/pack.py` repacks the bundle
after any change in `bundle/`; the tests fail when the packed bundle and `bundle/` differ.
