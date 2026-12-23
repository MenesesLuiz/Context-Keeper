#!/usr/bin/env bash
# Claude Code UserPromptSubmit hook: when the message names a folder of the brain, adds that
# folder's "Estado atual" / "Current state" section and its index path to the context, once per
# folder per session, so the AI knows what the user means without searching.
#
#   - Candidates: folders up to two levels deep that have an index note (Indice.md or Index.md).
#   - A name matches only clearly: whole words, accents removed, lowercase, hyphen = space, at
#     least 4 letters, never a generic structure name (Projetos, Inbox, 1-Projects...).
#   - More than 2 folders named in one message: nothing is added (the message is not about one).
#   - What was added is remembered in .context-keeper/state/<session>.prompt.
#   Prints nothing at all when there is nothing to add. Runs on every message: keep it fast
#   (bash builtins, one sed, one awk per folder added).
#
# Usage: prompt-context.sh [brain-folder]     (the hook's JSON arrives on stdin)

set -u
. "$(dirname "$0")/lib.sh"
ck_resolve_brain "${1:-}" || exit 0
MAX_CHARS=1500

# Only the first 16 KB: a pasted log must not slow every message (session_id comes first).
IFS= read -r -d '' -n 16384 input
case "$input" in *'"prompt"'*) ;; *) exit 0 ;; esac
case "$input" in *'"session_id"'*) ;; *) exit 0 ;; esac
# Session id, letters, digits, _ and - only.
session="${input#*\"session_id\"}"; session="${session#*\"}"; session="${session%%\"*}"
session="${session//[^A-Za-z0-9_-]/}"
[ -n "$session" ] || exit 0
# The prompt's JSON string: escaped backslashes and quotes, then \n \t \r \/ become spaces, so
# the string ends at the first quote left.
prompt="${input#*\"prompt\"}"; prompt="${prompt#*\"}"
prompt="${prompt//\\\\/ }"; prompt="${prompt//\\\"/ }"
prompt="${prompt%%\"*}"
prompt="${prompt//\\[ntr\/]/ }"

# Candidate folders (relative path and name) with an index note.
paths=(); names=""
for d in "$BRAIN"/*/ "$BRAIN"/*/*/; do
  d="${d%/}"
  [ -f "$d/Indice.md" ] || [ -f "$d/Index.md" ] || continue
  paths+=("${d#"$BRAIN"/}"); names="$names${d##*/}"$'\n'
done
[ "${#paths[@]}" -gt 0 ] || exit 0

# One sed normalizes the prompt (first line) and the folder names (one per line).
normalized="$(printf '%s\n%s' "$prompt" "$names" | LC_ALL=C sed -E '
  s/(à|á|â|ã|ä|À|Á|Â|Ã|Ä)/a/g; s/(è|é|ê|ë|È|É|Ê|Ë)/e/g; s/(ì|í|î|ï|Ì|Í|Î|Ï)/i/g
  s/(ò|ó|ô|õ|ö|Ò|Ó|Ô|Õ|Ö)/o/g; s/(ù|ú|û|ü|Ù|Ú|Û|Ü)/u/g; s/(ç|Ç)/c/g; s/(ñ|Ñ)/n/g
  y/ABCDEFGHIJKLMNOPQRSTUVWXYZ/abcdefghijklmnopqrstuvwxyz/
  s/[^a-z0-9]+/ /g; s/^ //; s/ $//')"

matched=(); i=0; first=1
while IFS= read -r n; do
  if [ "$first" = 1 ]; then text=" $n "; first=0; continue; fi
  rel="${paths[$i]}"; i=$((i + 1))
  # Generic structure names, also PARA-numbered (1-Projetos), never match.
  case "${n#[0-9] }" in
    projetos|projects|areas|recursos|resources|arquivo|archive|decisoes|decisions|templates|inbox|\
    diario|journal|perfil|profile|pesquisa|research|ambiente|environment|estudos|studies) continue ;;
  esac
  letters="${n// /}"
  [ "${#letters}" -ge 4 ] || continue
  case "$text" in *" $n "*) matched+=("$rel") ;; esac
done <<< "$normalized"
[ "${#matched[@]}" -ge 1 ] && [ "${#matched[@]}" -le 2 ] || exit 0

# Once per folder per session.
state_dir="$BRAIN/.context-keeper/state"; state="$state_dir/$session.prompt"
new_session=1; [ -f "$state" ] && new_session=0
context=""
for rel in "${matched[@]}"; do
  if [ "$new_session" = 0 ]; then
    seen=0
    while IFS= read -r line; do [ "$line" = "$rel" ] && seen=1; done < "$state"
    [ "$seen" = 1 ] && continue
  fi
  if [ -f "$BRAIN/$rel/Indice.md" ]; then index="$BRAIN/$rel/Indice.md"; BRAIN_LANG=pt-BR
  else index="$BRAIN/$rel/Index.md"; BRAIN_LANG=en; fi
  # The section up to the next heading of the same or higher level, cut at a line (or, if its
  # first line is too long, at a space, never inside a UTF-8 character) near MAX_CHARS.
  section="$(awk -v max="$MAX_CHARS" '
    { sub(/\r$/, ""); gsub(/[\001-\010\013-\037]/, "") }
    on && /^#/ { h = $0; sub(/[^#].*/, "", h); if (length(h) <= lvl) exit }
    on {
      if (len + length($0) + 1 > max) {
        if (!body) { cut = substr($0, 1, max - len); sub(/ [^ ]*$/, "", cut); print cut " [...]" }
        exit
      }
      print; len += length($0) + 1; if ($0 != "") body = 1; next
    }
    tolower($0) ~ /^#+[ \t]*(estado atual|current state)/ { on = 1; lvl = $0; sub(/[^#].*/, "", lvl); lvl = length(lvl); print; len = length($0) + 1 }
  ' "$index")"
  context="$context${context:+$'\n\n'}$(ck_msg prompt "${rel##*/}" "$index")${section:+$'\n'$section}"
  mkdir -p "$state_dir" 2>/dev/null && printf '%s\n' "$rel" >> "$state"
done
[ -n "$context" ] || exit 0

# Clean up state from old sessions, once per session.
[ "$new_session" = 1 ] && find "$state_dir" -name '*.prompt' -mtime +30 -delete 2>/dev/null

context="${context//\\/\\\\}"; context="${context//\"/\\\"}"
context="${context//$'\t'/\\t}"; context="${context//$'\n'/\\n}"
printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"%s"}}\n' "$context"
exit 0
