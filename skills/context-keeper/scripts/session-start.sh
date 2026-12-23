#!/usr/bin/env bash
# Claude Code SessionStart hook. Whatever it prints enters the AI's context.
#
#   - Every time, when sync is on: pulls changes made on another machine (sync.sh) and reports
#     them to the AI. A pending sync or local commit failure is reported in any case.
#   - Every time: brings the map in the root file (CLAUDE.md) up to date with the real folders.
#     If the map changed, it prints the new map, because Claude Code may have loaded the old
#     root file already.
#   - Every time, when "environment": true: updates this machine's note and reports an unknown
#     machine or plugins and skills missing between machines (environment.sh).
#   - Only after a compaction: prints the now file and the latest journal entry, so the AI
#     resumes the work that was in progress. At a normal start nothing else is loaded: the root
#     file stays the only, neutral entry point and no project is favored.
#
# Usage: session-start.sh [brain-folder]     (the hook's JSON arrives on stdin)
# With no brain configured (see lib.sh) it prints nothing — the plugin may be installed
# before the brain exists.
#
# Optional variable: CONTEXT_KEEPER_MAX_BYTES, cap on what is printed
# (default 8000; Claude Code accepts up to 10,000 characters).

set -u
. "$(dirname "$0")/lib.sh"
ck_resolve_brain "${1:-}" || exit 0
ck_load_names
MAX_BYTES="${CONTEXT_KEEPER_MAX_BYTES:-8000}"

input="$(cat 2>/dev/null || true)"
source_event="$(printf '%s' "$input" | sed -n 's/.*"source"[[:space:]]*:[[:space:]]*"\([a-z]*\)".*/\1/p' | head -n1)"

# Bring changes made on another machine first (only when sync is on; offline is skipped quietly).
sync_report=""
if ck_sync_enabled; then
  sync_report="$(CONTEXT_KEEPER_SYNC_SOFT=1 bash "$(dirname "$0")/sync.sh" "$BRAIN" pull 2>/dev/null)"
fi
sync_failed="$(head -n1 "$BRAIN/.context-keeper/state/sync.failed" 2>/dev/null)"

# Before the map, so a machine note folder created now is already in it.
env_report=""
ck_environment_enabled && env_report="$(bash "$(dirname "$0")/environment.sh" "$BRAIN" 2>/dev/null)"

map_report="$(bash "$(dirname "$0")/update-map.sh" "$BRAIN" 2>/dev/null)"

{
  titled=0
  title_once() { [ "$titled" = 1 ] || { ck_msg title "$BRAIN"; echo; titled=1; }; }

  pulled="$(printf '%s\n' "$sync_report" | sed -n 's/^sync: pulled: //p')"
  if [ -n "$pulled" ]; then title_once; ck_msg synced "$pulled"; echo; echo; fi
  # A blocked or failed commit is reported as such (the push never started); anything else is a sync failure.
  case "$sync_failed" in
    '') ;;
    commit*) title_once; ck_msg commitfail "$sync_failed"; echo; echo ;;
    *) title_once; ck_msg syncfail "$sync_failed"; echo; echo ;;
  esac

  case "$map_report" in
    *"map: updated"*)
      title_once
      ck_msg map "$ROOT_FILE"; echo
      tr -d '\r' < "$BRAIN/$ROOT_FILE" | awk '/<!-- context-keeper:map:start -->/{on=1; next} /<!-- context-keeper:map:end -->/{on=0} on'
      missing="$(printf '%s\n' "$map_report" | sed -n 's/^map: without description://p')"
      [ -n "$missing" ] && { ck_msg nodesc "$missing"; echo; }
      echo
      ;;
  esac

  if [ -n "$env_report" ]; then title_once; printf '%s\n\n' "$env_report"; fi

  if [ "$source_event" = "compact" ]; then
    title_once
    if [ -n "$NOW_FILE" ]; then
      ck_msg compacted "$NOW_FILE"; echo
    fi
    if [ -n "$ROOT_FILE" ]; then
      ck_msg rules "$BRAIN/$ROOT_FILE"; echo
    fi
    echo
    if [ -n "$NOW_FILE" ]; then
      echo "## $NOW_FILE"
      cat "$BRAIN/$NOW_FILE"
      echo
    fi
    if [ -n "$JOURNAL_DIR" ]; then
      latest="$(ls -1 "$BRAIN/$JOURNAL_DIR/" 2>/dev/null | grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}\.md$' | sort | tail -n1)"
      if [ -n "$latest" ]; then
        ck_msg journal "$JOURNAL_DIR/$latest"; echo
        tail -n 25 "$BRAIN/$JOURNAL_DIR/$latest"
      fi
    fi
  fi
} | head -c "$MAX_BYTES"

exit 0
