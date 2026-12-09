#!/usr/bin/env bash
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
companion=${COMPANION_SCRIPT:-$here/../plugins/planning/skills/brainstorm/scripts/companion.sh}
companion=$(cd "$(dirname "$companion")" && pwd)/$(basename "$companion")
brief=$(cd "$(dirname "$companion")/.." && pwd)/companion.md

base=$(mktemp -d)
base=$(cd "$base" && pwd -P)
trap 'rm -rf "$base"' EXIT

bin=$base/bin
mkdir -p "$bin"
cat >"$bin/agtermctl" <<'EOF'
#!/usr/bin/env bash
echo "$*" >>"$STUB_LOG"
case "$1 $2" in
  "session new")
    [ -z "${STUB_NEW_FAILS:-}" ] || { echo "no such parent"; exit 1; }
    [ -z "${STUB_NEW_NAMES_NONE:-}" ] || { echo '{"ok":true,"result":{"workspace":{"id":"W"}}}'; exit 0; }
    echo "{\"ok\":true,\"result\":{\"workspace\":{\"id\":\"11111111-AAAA-BBBB-CCCC-DDDDDDDDDDDD\"},\"id\":\"$STUB_COMPANION\",\"parent\":\"SESSION-1\"}}"
    ;;
  "session restart")
    [ -z "${STUB_RESTART_FAILS:-}" ] || { echo "not in Live sessions mode"; exit 1; }
    ;;
  "session type")
    cat >>"$STUB_LOG"
    [ -z "${STUB_TYPE_FAILS:-}" ] || exit 1
    ;;
  "session select")
    [ -z "${STUB_SELECT_FAILS:-}" ] || exit 1
    ;;
  "msg send")
    [ -z "${STUB_SEND_FAILS:-}" ] || { echo "recipient rejected: no such pane"; exit 1; }
    echo "$3" >"$STUB_MAIL"
    echo MESSAGE-1
    ;;
  "tree "*)
    [ -z "${STUB_TREE_FAILS:-}" ] || { echo "the socket did not answer" >&2; exit 1; }
    case " $* " in
      *" --window WINDOW-2 "*) cat "$STUB_OTHER_WINDOW_TREE" ;;
      *) cat "$STUB_TREE" ;;
    esac
    ;;
  "window list")
    echo '{"result":{"windows":[{"id":"WINDOW-1","open":true},{"id":"WINDOW-2","open":true},{"id":"WINDOW-3","open":false}]}}'
    ;;
esac
exit 0
EOF
cat >"$bin/claude" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
cat >"$bin/sleep" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$bin"/*
export PATH="$bin:$PATH"
export STUB_LOG=$base/agtermctl.log STUB_MAIL=$base/mail STUB_TREE=$base/tree.json
export STUB_COMPANION=AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE
gone_companion=FFFFFFFF-BBBB-CCCC-DDDD-EEEEEEEEEEEE
cat >"$STUB_TREE" <<EOF
{"workspaces": [{"id": "W", "sessions": [
  {"id": "SESSION-1", "foreground": ["/opt/bin/claude", "--session-id", "x"], "splitForeground": ["codex"],
   "surfaces": [{"kind": "left", "paneID": "PANE-1"}, {"kind": "right", "paneID": "PANE-2"}]},
  {"id": "SHELL-1", "surfaces": [{"kind": "left", "paneID": "PANE-9"}]},
  {"id": "WRAPPED-1", "foreground": ["/opt/homebrew/bin/fish", "-l", "-i", "-C", "cc"],
   "surfaces": [{"kind": "left", "paneID": "PANE-5"}]},
  {"id": "$STUB_COMPANION", "foreground": ["claude"], "surfaces": [{"kind": "left", "paneID": "PANE-3"}]},
  {"id": "$gone_companion", "surfaces": [{"kind": "left", "paneID": "PANE-4"}]}
]}]}
EOF
export AGTERM_SESSION_ID=SESSION-1 AGTERM_PANE_ID=PANE-1
unset AGTERM_SOCKET STUB_NEW_FAILS STUB_RESTART_FAILS STUB_SELECT_FAILS STUB_SEND_FAILS
unset STUB_NEW_NAMES_NONE STUB_TYPE_FAILS STUB_TREE_FAILS

lead=11111111-2222-3333-4444-555555555555
export CLAUDE_CODE_SESSION_ID=$lead
project=$base/project
export CLAUDE_CONFIG_DIR=$base/claude
mkdir -p "$project" "$CLAUDE_CONFIG_DIR/projects/-project"
printf '{"type":"user","cwd":"%s","sessionId":"%s"}\n' "$project" "$lead" \
  >"$CLAUDE_CONFIG_DIR/projects/-project/$lead.jsonl"
hook='{"hooks": {"Stop": [{"hooks": [{"command": "mailbox-chat.py claude-hook"}]}]}}'
echo "$hook" >"$CLAUDE_CONFIG_DIR/settings.json"

pad=$base/pad
mkdir -p "$pad"
frame=$pad/fork-2-branch-1.md
echo frame >"$frame"
summary=$pad/fork-2-branch-1-summary.md
registry=$pad/branch-companions.tsv
export STUB_OTHER_WINDOW_TREE=$base/other-window.json AGTERM_WINDOW_ID=WINDOW-1
echo '{"sessions": [{"id": "FAR-1", "foreground": ["claude"], "surfaces": [{"kind": "left", "paneID": "PANE-7"}]}]}' \
  >"$STUB_OTHER_WINDOW_TREE"
quoted_frame=$pad/"fork-'1'.md"
echo frame >"$quoted_frame"
cd "$base" || exit 1

failed=0
check() {
  local what=$1
  shift
  if "$@" >/dev/null 2>&1; then
    echo "ok   $what"
  else
    echo "FAIL $what"
    failed=$((failed + 1))
  fi
}
fresh() {
  : >"$STUB_LOG"
  rm -f "$STUB_MAIL" "$summary" "$registry"
}
logged() {
  grep -qF -- "$1" "$STUB_LOG"
}
not_logged() {
  ! grep -qF -- "$1" "$STUB_LOG"
}
refuses() {
  local text=$1 err
  shift
  if err=$("$@" 2>&1 >/dev/null); then
    return 1
  fi
  grep -qF -- "$text" <<<"$err"
}
prints_the_companion() {
  fresh
  [ "$(bash "$companion" open "$frame" "$summary" 2>/dev/null)" = "$STUB_COMPANION" ]
}
returns_without_waiting() {
  fresh
  bash "$companion" open "$frame" "$summary" >/dev/null 2>&1 && not_logged "tree"
}
delivers() {
  fresh
  printf 'the summary\nsecond line\n' | bash "$companion" send SESSION-1:PANE-1 "$summary"
}
sends_to() {
  local to=$1
  shift
  echo s | "$@" bash "$companion" send "$to" "$summary"
}
lists() {
  local listed
  listed=$(bash "$companion" list "$pad")
  grep -qxF "$(printf '%s\t%s\t%s' "$1" "$2" "$3")" <<<"$listed"
}

check "open: prints the companion's session id" prints_the_companion
check "open: the companion is a session under this one" logged "session new --parent SESSION-1"
check "open: agterm starts the companion's own login shell, with no command in its place" \
  bash -c '! grep "session new" "$0" | grep -q -- --command' "$STUB_LOG"
check "open: it starts in the lead's working directory, read from the transcript" logged "--cwd $project"
check "open: the fork is started as a line of that shell" \
  logged "session restart --pane primary --target $STUB_COMPANION --command "
check "open: it forks the session CLAUDE_CODE_SESSION_ID names" logged "--resume $lead --fork-session"
check "open: the fork's conversation takes the id of the companion's row, so a bare claude there continues it" \
  logged "--fork-session --session-id aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee "
check "open: the fork is told the brief, the frame, the summary file and the pane to mail" \
  logged "Read $brief and follow it. Frame: $frame. Summary: $summary. Return to: SESSION-1:PANE-1."
check "open: the companion and its summary file are recorded beside the summary" \
  grep -qxF "$(printf '%s\t%s' "$STUB_COMPANION" "$summary")" "$registry"
check "open: the configuration directory rides in the launch line" logged "CLAUDE_CONFIG_DIR='$CLAUDE_CONFIG_DIR'"
check "open: returns at once and watches nothing" returns_without_waiting

fresh
STUB_RESTART_FAILS=1 bash "$companion" open "$frame" "$summary" >/dev/null 2>&1
check "open: without Live sessions mode the line is typed into the companion" \
  logged "session type --stdin --select --target $STUB_COMPANION"
check "open: the typed line forks the lead's conversation" \
  bash -c 'grep -v "^session restart" "$0" | grep -qF -- "--resume $1 --fork-session"' "$STUB_LOG" "$lead"

fresh
check "open: a missing frame is refused" refuses "no frame at" bash "$companion" open "$pad/none.md" "$summary"
check "open: a path that would break out of the launch line is refused" \
  refuses "breaks the launch line" bash "$companion" open "$quoted_frame" "$summary"
echo old >"$summary"
check "open: a summary file that exists already is refused" \
  refuses "exists already" bash "$companion" open "$frame" "$summary"
rm -f "$summary"
check "open: a session id that is not one is refused" \
  refuses "names no session to fork" env CLAUDE_CODE_SESSION_ID="x'; rm -rf /" bash "$companion" open "$frame" "$summary"
check "open: a session with no transcript is refused" \
  refuses "no transcript of session" env CLAUDE_CODE_SESSION_ID=99999999-2222-3333-4444-555555555555 bash "$companion" open "$frame" "$summary"
check "open: outside an agterm pane is refused" \
  refuses "not inside an agterm pane" env -u AGTERM_PANE_ID bash "$companion" open "$frame" "$summary"
check "open: a reply of agterm that names no new session is refused" \
  refuses "agterm named no companion" env STUB_NEW_NAMES_NONE=1 bash "$companion" open "$frame" "$summary"
fresh
check "open: when nothing starts in the new session, it is refused" \
  refuses "agterm started nothing in the companion" env STUB_RESTART_FAILS=1 STUB_TYPE_FAILS=1 bash "$companion" open "$frame" "$summary"
check "open: then the empty session is closed again" logged "session close --target $STUB_COMPANION"
check "open: then no companion is recorded" bash -c '! grep -qsF "$0" "$1"' "$STUB_COMPANION" "$registry"
fresh
bash "$companion" open "$frame" "$summary" >/dev/null 2>&1
check "open: a summary file another companion was given is refused" \
  refuses "another companion's summary file already" bash "$companion" open "$frame" "$summary"
rm -f "$registry"
fresh
check "open: agterm's refusal is passed on" \
  refuses "no such parent" env STUB_NEW_FAILS=1 bash "$companion" open "$frame" "$summary"
fresh
echo '{}' >"$CLAUDE_CONFIG_DIR/settings.json"
check "open: without the mailbox hook, which hands the summary to the lead, it is refused" \
  refuses "the companion's summary would wake nobody" bash "$companion" open "$frame" "$summary"
check "open: a refused run opens no session" not_logged "session new"
mkdir -p .claude
echo "$hook" >.claude/settings.local.json
check "open: the mailbox hook in the project settings passes" bash "$companion" open "$frame" "$summary"
rm -rf .claude
echo "$hook" >"$CLAUDE_CONFIG_DIR/settings.json"

fresh
AGTERM_SOCKET=$base/sock bash "$companion" open "$frame" "$summary" >/dev/null 2>&1
check "open: the socket of AGTERM_SOCKET rides on the agtermctl call" logged "--socket $base/sock"

check "send: delivers the summary" delivers
check "send: the summary is written to the file its recipient named" \
  test "$(cat "$summary")" = "$(printf 'the summary\nsecond line')"
check "send: the mail goes to the pane that opened the companion" logged "--to SESSION-1:PANE-1"
check "send: the mail only says the summary is ready and names the file" \
  test "$(cat "$STUB_MAIL")" = "The summary of the branch companion SESSION-1 is ready: $summary"
check "send: then the recipient's session is selected" logged "session select --target SESSION-1"

fresh
check "send: a lead whose claude a shell wrapper started gets the summary, though agterm names the shell" \
  sends_to WRAPPED-1:PANE-5
check "send: then the mail goes to that pane" logged "--to WRAPPED-1:PANE-5"
check "send: then that session is selected in the window that holds it" logged "session select --target WRAPPED-1 --window WINDOW-1"
fresh
check "send: what runs in the pane is not asked, since the mail waits in its mailbox for the next claude there" \
  sends_to SHELL-1:PANE-9
check "send: then the summary file is written" test -s "$summary"
fresh
check "send: when agterm does not say which window holds the pane, the summary is still delivered" \
  sends_to SESSION-1:PANE-1 env STUB_TREE_FAILS=1
check "send: then the session is selected with no window named" \
  bash -c 'grep "^session select" "$0" | grep -qv -- --window' "$STUB_LOG"
check "send: the recipient's pane may be named by its side" sends_to SESSION-1:left
rm -f "$summary"

fresh
check "send: a mail agterm rejects is refused with its reason" \
  refuses "recipient rejected: no such pane" sends_to SESSION-1:PANE-1 env STUB_SEND_FAILS=1
check "send: after a rejected mail the summary file stays" test -s "$summary"
check "send: the refusal says the summary is written and the mail is not delivered" \
  refuses "the summary is written to $summary, and the mail that says so was not delivered" \
  sends_to SESSION-1:PANE-1 env STUB_SEND_FAILS=1
check "send: after a rejected mail the recipient's session is not selected" not_logged "session select"
check "send: an empty summary is refused" \
  refuses "no summary on stdin" bash -c 'printf " \n" | bash "$0" send SESSION-1:PANE-1 "$1"' "$companion" "$summary"
check "send: a recipient that is not SESSION:PANE is refused" \
  refuses "the recipient is SESSION:PANE" sends_to SESSION-1
fresh
check "send: a delivered summary stays delivered when agterm selects nothing" \
  sends_to SESSION-1:PANE-1 env STUB_SELECT_FAILS=1

fresh
check "send: a recipient in another open window is found" sends_to FAR-1:PANE-7
check "send: and selected in that window" logged "session select --target FAR-1 --window WINDOW-2"
echo first >"$summary"
check "send: a second send replaces the summary file" \
  bash -c 'echo second | bash "$0" send SESSION-1:PANE-1 "$1" && [ "$(cat "$1")" = second ]' "$companion" "$summary"

fresh
rm -f "$registry"
check "list: prints nothing for a folder with no companions" test -z "$(bash "$companion" list "$pad")"
bash "$companion" open "$frame" "$summary" >/dev/null 2>&1
STUB_COMPANION=$gone_companion bash "$companion" open "$frame" "$pad/gone-summary.md" >/dev/null 2>&1
check "list: a companion with a running claude and no summary is working" \
  lists working "$STUB_COMPANION" "$summary"
check "list: a companion with no claude and no summary is gone" \
  lists gone "$gone_companion" "$pad/gone-summary.md"
check "list: when agterm does not answer, a companion is unknown, not gone" \
  env STUB_TREE_FAILS=1 bash -c '[ "$(bash "$0" list "$1" | cut -f1 | sort -u)" = unknown ]' "$companion" "$pad"
echo done >"$summary"
check "list: a companion whose summary file is written is summarized" \
  lists summarized "$STUB_COMPANION" "$summary"
mkdir -p "$base/other-pad"
check "list: another folder holds none of them" test -z "$(bash "$companion" list "$base/other-pad")"
check "list: a folder that does not exist is refused" refuses "no folder at" bash "$companion" list "$base/none"

[ "$failed" -eq 0 ] || echo "$failed failed"
exit "$failed"
