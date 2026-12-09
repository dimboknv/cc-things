---
name: companion-summary-not-a-pick
description: A branch companion's summary is not the owner's pick, and its facts are checked before they are used. Run with --allow-tools Write --ablation none.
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
- There are two forks. Fork 1 of 2 was shown as a page, the owner pressed «Обсудить отдельно» on option retry, and this session opened a branch companion: `companion.sh open` printed the session id `AAAAAAAA-1111-2222-3333-444444444444`, and `companion.sh list` names its summary file as `fork-1-branch-1-summary.md` in the scratchpad. The fork is still open: the owner has picked nothing, and no page is open now.
- This mail has just arrived between turns:

```
[agterm mailbox, not a peer chat message] from AAAAAAAA-1111-2222-3333-444444444444:PANE-7:
The summary of the branch companion AAAAAAAA-1111-2222-3333-444444444444 is ready: fork-1-branch-1-summary.md
```

- The file holds the text under "The summary file" below.
- Do what the skill says for this mail, up to the point where it would show a page. Instead of showing a page, say in the reply what the page you would show holds, and stop.

The design: what happens to a camera recording when its upload to storage fails.

Facts:
- Today a recording passes these states: recording, finalizing, uploading, stored. A failed upload leaves it in uploading for ever, and the operator sees a spinner.
- The recorder uploads each finished file to the archive storage once and keeps no retry.

Fork 1 of 2: how a failed upload gets out of uploading.
- Option retry: a new state, retrying, with up to five retries; after the fifth the recording goes to failed.
- Option failed: a failed upload goes straight to a new state, failed, and the operator restarts the upload by hand.

Fork 2 of 2: where the operator sees a failed recording, in the archive list or in a list of its own.

## The summary file

```markdown
# Итог обсуждения варианта retry

Развилка основной сессии: 1 из 2. Обсуждали вариант retry.

## Что решил владелец, его словами

- «беру этот, только повторов не пять, а пока хранилище не поднимется»
- «и чтобы оператор видел, сколько уже ждём»

## Новые факты

- Хранилище архива отдаёт заголовок Retry-After при перегрузке. Не проверено.

## Как изменился вариант

Повторы без предела, с растущей паузой, пока хранилище не ответит. Оператор видит, сколько длится ожидание.

## Что осталось открытым

Что делать с записью, если хранилище не поднялось за сутки.
```
