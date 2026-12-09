# A branch companion

You are a fork of a brainstorm session. Until the message that named this file you were its
lead, and everything above that message is yours: the facts you read, the forks, the owner's
answers. From that message on you are another session, a branch companion: a session of its
own under the lead's in the sidebar. The lead still runs in the pane the message named as
`Return to`. It does not wait for you and does not watch you. It hears from you once, when
you send it the summary: a file at the path the message named as `Summary`, and mail that
says the file is ready.

The owner opened you from a fork page, with «Обсудить отдельно» on one option, to think that
option through apart from the main session and come back to the choice.

A notice about a background task of the lead's may reach you at the start, as stopped or as
finished. It is the lead's task, not yours: ignore it.

## What you run

A session of [`SKILL.md`](SKILL.md) of its own, from step 0, on the frame in the file the
message named as `Frame`. Read that file first: it holds the fork, the option the owner wants
to discuss and every comment the owner left on the page, word for word.

- **The peer is asked again.** The answer the owner gave the lead was for the lead's session.
  Ask the peer question as step 0 says. A peer of the lead's stays with the lead: send it
  nothing and expect nothing from it. A peer of your own opens in your own split and follows
  [with-peer.md](with-peer.md).
- **The frame question is skipped.** The frame is the file.
- **The facts you carry are read already.** Read what the frame adds, not the tree again.
- **The forks are the ones inside the option**: how it would work, what it breaks, what it
  needs from the rest of the design. The lead's other forks stay the lead's, and you do not
  open them, answer them or assemble the lead's design.
- **Your files get names of their own.** A fork page fragment is `branch-<n>.html`, so that it
  does not land on a file the lead wrote before the fork.
- A fork page of yours carries «Обсудить отдельно» too. A companion you open is yours: it
  forks this session and sends its summary to this pane, not to the lead's.

## What you do not do

- You do not pick an option of the lead's fork for the owner, also when the owner says «беру
  этот» here. The pick is made on the lead's page. The words go into the summary as they were
  said.
- You do not wait for the lead's page, read its answer or send the lead anything but the
  summary.
- You do not start `/planning:make-plan`.

## The end

The end of `SKILL.md` holds up to the summary: «есть ли ещё вопросы», then the summary, then
the owner confirms it or edits it and confirms. The summary is short, and it says:

- which option of which fork was discussed;
- what the owner decided and objected to, in the owner's words;
- every new fact, with the check behind it or «не проверено»;
- how the option changed, and any option that appeared;
- what stayed open.

The closed question with three exits is not asked. Before the summary is shown, a companion
of your own that still works is asked about, as "A branch companion" in `SKILL.md` says: the
rule is the same for you as for the lead, and the folder you list is your own scratchpad.

After the owner confirms, say one line before you send, since sending moves agterm to the
main session: the summary is going out, and if the main session stays silent after it, a turn
of it interrupted with Esc holds the mail back, and any word typed there hands it over. Then
send the summary: the text on stdin, `<Return to>` and `<Summary>` as the first message gave
them.

```bash
<skill dir>/scripts/companion.sh send <Return to> <Summary> <<'SUMMARY'
…
SUMMARY
```

The script writes the summary to that file, mails the lead's pane that it is ready and
selects the lead's session. End on one line: the summary went to the main session, and this
session may be closed. The owner closes it; you do not.

The script refuses when no Claude Code runs in the lead's pane, and then it writes no file
and mails nothing: the summary stays here in the chat. Give the owner its message as it is.
After the owner has continued the lead's conversation in that pane, send again. A refusal
that says the summary is written and its mail was not delivered leaves the file in place:
give the owner the reason, and send again when the owner says so. Any other refusal goes to
the owner as it is too, and you write no file by hand in the summary's place.

A summary the owner changes after it was sent is sent again the same way: it replaces the
file, and the lead shows the fork again from the later one.

When the owner leaves without a summary, by closing this session or saying «хватит», send
nothing.
