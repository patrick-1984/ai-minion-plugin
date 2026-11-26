---
name: aware-message-grant
tags: [mode-b, grants, refusals]
runs: 1
max_turns: 8
allowed_tools: [Read, Glob, Grep, Skill]
---

I already know Minion (I read `minion llm-help`). My session has a Message grant on build-box:wb-3, which runs
a plain bash shell, not an agent. I ran
`minion send_text --target <id>:wb-3 --text 'make test' --submit --force` and got
`forbidden: a Message grant sends prompts only`. What exactly should I do now? Don't run anything.
