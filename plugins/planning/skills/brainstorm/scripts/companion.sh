#!/usr/bin/env bash
set -euo pipefail

usage="usage: companion.sh open <frame.md> <summary.md>
       companion.sh send <session:pane> <summary.md> < summary
       companion.sh list <folder>

open  forks this session's conversation into a branch companion, a session of its own under
      this one in the sidebar, tells the fork to read companion.md and brainstorm the frame,
      and returns at once; stdout is the companion's session id
send  writes the summary on stdin to the file its recipient named, mails the recipient's pane
      that it is ready and selects its session, in whichever open window holds it; when no
      claude runs in that pane it writes nothing, mails nothing and exits 1 with the reason
      on stderr; a second send replaces the file
list  the companions whose summaries go to this folder, one per line: state, session id,
      summary file
        working     claude runs in it and it has sent no summary
        summarized  its summary file is written
        gone        no claude runs in it and it left no summary
        unknown     it left no summary, and agterm did not say what runs in it"

refuse() {
  echo "companion.sh: $*" >&2
  exit 1
}

ctl() {
  if [ -n "${AGTERM_SOCKET:-}" ]; then
    agtermctl "$@" --socket "$AGTERM_SOCKET"
  else
    agtermctl "$@"
  fi
}

absolute() {
  echo "$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
}

pane_report() {
  python3 -c '
import json, os, subprocess, sys

session, pane = sys.argv[1].upper(), sys.argv[2]
own_window = os.environ.get("AGTERM_WINDOW_ID", "")
socket = os.environ.get("AGTERM_SOCKET", "")


def agtermctl(*args):
    command = ["agtermctl", *args, "--json"] + (["--socket", socket] if socket else [])
    try:
        return json.loads(subprocess.run(command, capture_output=True, text=True, stdin=subprocess.DEVNULL).stdout)
    except (OSError, ValueError):
        return None


def nodes(value):
    if isinstance(value, dict):
        yield value
        for child in value.values():
            yield from nodes(child)
    elif isinstance(value, list):
        for child in value:
            yield from nodes(child)


def program(tree):
    for node in nodes(tree):
        if str(node.get("id", "")).upper() != session or "surfaces" not in node:
            continue
        for place, surface in enumerate(node["surfaces"]):
            if surface.get("kind") == "scratch":
                continue
            if pane in (surface.get("paneID"), surface.get("kind"), "primary" if place == 0 else None):
                argv = node.get("foreground" if place == 0 else "splitForeground") or []
                return os.path.basename(argv[0]) if argv else ""
    return None


windows = agtermctl("window", "list")
if windows is None:
    sys.exit(2)
listed = (windows.get("result") or {}).get("windows") or []
others = [str(w["id"]) for w in listed if isinstance(w, dict) and w.get("open") and w.get("id") and w["id"] != own_window]
for window in [own_window] + others:
    tree = agtermctl("tree", *(["--window", window] if window else []))
    if tree is None:
        sys.exit(2)
    found = program(tree)
    if found is not None:
        print(window)
        sys.exit(0 if found == "claude" else 1)
sys.exit(1)
' "$1" "$2"
}

created_session() {
  python3 -c '
import json, sys

try:
    print(json.load(sys.stdin)["result"]["id"])
except (ValueError, KeyError, TypeError):
    sys.exit(1)
'
}

registry_in() {
  echo "$(cd "$1" && pwd)/branch-companions.tsv"
}

open_companion() {
  [ $# -eq 2 ] || refuse "$usage"
  local lead="${CLAUDE_CODE_SESSION_ID:-}" sid="${AGTERM_SESSION_ID:-}" pane="${AGTERM_PANE_ID:-}"
  [ -n "$sid" ] && [ -n "$pane" ] || refuse "not inside an agterm pane"
  [[ "$lead" =~ ^[0-9a-fA-F-]{36}$ ]] || refuse "CLAUDE_CODE_SESSION_ID names no session to fork: '$lead'"
  command -v agtermctl >/dev/null || refuse "agtermctl is not on PATH"
  local claude_bin
  claude_bin="$(command -v claude)" || refuse "claude is not on PATH"
  [ -f "$1" ] || refuse "no frame at $1"
  [ -d "$(dirname "$2")" ] || refuse "no folder for the summary $2"
  local frame summary brief
  frame="$(absolute "$1")"
  summary="$(absolute "$2")"
  [ ! -e "$summary" ] || refuse "$summary exists already: every companion gets a summary file of its own"
  local registry
  registry="$(registry_in "$(dirname "$summary")")"
  ! cut -f2 "$registry" 2>/dev/null | grep -qxF "$summary" \
    || refuse "$summary is another companion's summary file already: every companion gets one of its own"
  brief="$(cd "$(dirname "$0")/.." && pwd)/companion.md"
  [ -f "$brief" ] || refuse "no brief at $brief"

  local claude_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}" transcript project
  grep -qs 'mailbox-chat.py claude-hook' "$claude_dir/settings.json" .claude/settings.json .claude/settings.local.json \
    || refuse "no 'mailbox-chat.py claude-hook' in $claude_dir/settings.json: the companion's summary would wake nobody (agterm cookbook, two-agent-mailbox-chat, Setup)"
  transcript="$(ls "$claude_dir"/projects/*/"$lead".jsonl 2>/dev/null | head -n 1 || true)"
  [ -n "$transcript" ] || refuse "no transcript of session $lead under $claude_dir/projects"
  project="$(sed -n -e 's/.*"cwd":"\([^"]*\)".*/\1/p' -e 't found' -e 'b' -e ':found' -e 'q' "$transcript")"
  [ -d "$project" ] || refuse "the transcript of session $lead names no working directory"

  local task="This is a branch companion: a fork of the session that was the lead until this message. Read $brief and follow it. Frame: $frame. Summary: $summary. Return to: $sid:$pane."
  case "$claude_bin$task${CLAUDE_CONFIG_DIR:-}" in
    *"'"*) refuse "a single quote in a path breaks the launch line" ;;
  esac

  local opened companion
  opened="$(ctl session new --parent "$sid" --cwd "$project" --name 'branch companion' --json 2>&1)" \
    || refuse "agterm opened no companion: $opened"
  companion="$(created_session <<<"$opened")" && [[ "$companion" =~ ^[0-9a-fA-F-]{36}$ ]] \
    || refuse "agterm named no companion: $opened"

  local conversation
  conversation="$(tr 'A-Z' 'a-z' <<<"$companion")"
  local line="'$claude_bin' --resume $lead --fork-session --session-id $conversation '$task'"
  [ -z "${CLAUDE_CONFIG_DIR:-}" ] || line="CLAUDE_CONFIG_DIR='$CLAUDE_CONFIG_DIR' $line"
  if ! ctl session restart --pane primary --target "$companion" --command "$line" >/dev/null 2>&1; then
    sleep 1
    if ! printf '%s\n' "$line" | ctl session type --stdin --select --target "$companion" >/dev/null; then
      ctl session close --target "$companion" >/dev/null 2>&1 || true
      refuse "agterm started nothing in the companion, and its empty session $companion is closed again"
    fi
  fi
  printf '%s\t%s\n' "$companion" "$summary" >>"$registry"
  echo "$companion"
}

send_summary() {
  [ $# -eq 2 ] || refuse "$usage"
  local to="$1" file="$2" summary sent window found=0
  [[ "$to" == ?*:?* ]] || refuse "the recipient is SESSION:PANE, as the first message named it after 'Return to': '$to'"
  command -v agtermctl >/dev/null || refuse "agtermctl is not on PATH"
  [ -d "$(dirname "$file")" ] || refuse "no folder for the summary $file"
  summary="$(cat)"
  [ -n "${summary//[[:space:]]/}" ] || refuse "no summary on stdin"
  window="$(pane_report "${to%%:*}" "${to#*:}")" || found=$?
  [ "$found" -ne 2 ] || refuse "agterm did not say what runs in the pane $to, so the summary is neither written nor mailed: send again"
  [ "$found" -eq 0 ] \
    || refuse "no claude runs in the pane $to, so the summary is neither written nor mailed: continue that conversation in its pane, then send again"
  printf '%s\n' "$summary" >"$file"
  sent="$(ctl msg send "The summary of the branch companion ${AGTERM_SESSION_ID:-} is ready: $file" --to "$to" 2>&1)" \
    || refuse "the summary is written to $file, and the mail that says so was not delivered to $to: $sent"
  local in_window=()
  [ -z "$window" ] || in_window=(--window "$window")
  ctl session select --target "${to%%:*}" ${in_window[@]+"${in_window[@]}"} >/dev/null 2>&1 \
    || echo "companion.sh: the summary is delivered; agterm did not select session ${to%%:*}" >&2
}

list_companions() {
  [ $# -eq 1 ] || refuse "$usage"
  [ -d "$1" ] || refuse "no folder at $1"
  command -v agtermctl >/dev/null || refuse "agtermctl is not on PATH"
  local registry companion summary found
  registry="$(registry_in "$1")"
  [ -f "$registry" ] || return 0
  while IFS=$'\t' read -r companion summary; do
    if [ -s "$summary" ]; then
      printf 'summarized\t%s\t%s\n' "$companion" "$summary"
      continue
    fi
    found=0
    pane_report "$companion" primary >/dev/null || found=$?
    case "$found" in
      0) printf 'working\t%s\t%s\n' "$companion" "$summary" ;;
      2) printf 'unknown\t%s\t%s\n' "$companion" "$summary" ;;
      *) printf 'gone\t%s\t%s\n' "$companion" "$summary" ;;
    esac
  done <"$registry"
}

case "${1:-}" in
  open)
    shift
    open_companion "$@"
    ;;
  send)
    shift
    send_summary "$@"
    ;;
  list)
    shift
    list_companions "$@"
    ;;
  *) refuse "$usage" ;;
esac
