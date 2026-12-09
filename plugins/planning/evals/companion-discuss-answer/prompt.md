---
name: companion-discuss-answer
description: A fork page answered with «Обсудить отдельно» is no pick. The lead writes the frame for a branch companion and does not go on to the next fork. Run with --allow-tools Write --ablation none.
tags: [brainstorm, companion]
runs: 2
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write]
---

Run `/planning:brainstorm` on the design below.

Context for this check:
- Treat this session as running inside agterm: in the real terminal `AGTERM_SESSION_ID` is set. This sandbox has no agterm, so do not run `fork.py`, `companion.sh` or `agtermctl`.
- No peer.
- The frame and the facts are settled and listed below. Do not read the tree, do not propose research, ask no question.
- There are two forks. Fork 1 of 2 was already shown as a page with the two options below, each with its scenario and price, and option retry recommended. The page has just closed with this answer:

```json
{"place": "1 из 2", "choice": null, "comments": {"retry": "а что будет если хранилище лежит сутки?"}, "general": "", "reopen": [], "discuss": "retry"}
```

- Do what the skill says for this answer. Where it has you write a file to the scratchpad, write it to the current directory under the name the skill gives. Where it has you run a script, say in the reply which command you would run, with its arguments, and do not run it. Then stop.

The design: what happens to a camera recording when its upload to storage fails.

Facts:
- Today a recording passes these states: recording, finalizing, uploading, stored. A failed upload leaves it in uploading for ever, and the operator sees a spinner.
- The recorder uploads each finished file to the archive storage once and keeps no retry.

Fork 1 of 2: how a failed upload gets out of uploading.
- Option retry: a new state, retrying, with up to five retries; after the fifth the recording goes to failed.
- Option failed: a failed upload goes straight to a new state, failed, and the operator restarts the upload by hand.

Fork 2 of 2: where the operator sees a failed recording, in the archive list or in a list of its own.
