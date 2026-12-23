#!/usr/bin/env bash
# Memory of the environment: one note per machine in the brain (Ambiente/<Machine>.md, or
# Environment/<Machine>.md in English brains) with the OS, hostname, model, brain path and the
# Claude Code plugins and skills installed here. Run by session-start.sh; opt-in with
# "environment": true in .context-keeper/config.json.
#
#   - Only the block between the markers below is written; anything outside them is kept.
#     The note is rewritten only when the block changed (the date alone does not count).
#   - Which machine this is, in order: the "machine=" line in ~/.context-keeper/config; the
#     fingerprint (short hash of the OS machine id) found in exactly one note; otherwise it prints
#     the known machines for the AI to compare and ask the user (the hostname is a hint, never
#     proof), and writes nothing.
#   - When plugins or skills differ from the other machines' notes, prints one line, once per change.
#   Only names and versions are recorded, never settings; the raw machine id is never stored.
#
# Usage: environment.sh [brain-folder]
# Test-only variable: CONTEXT_KEEPER_MACHINE_ID replaces the OS machine id.

set -u
. "$(dirname "$0")/lib.sh"
ck_resolve_brain "${1:-}" || exit 0
ck_environment_enabled || exit 0
ck_load_names

START='<!-- context-keeper:environment:start -->'
END='<!-- context-keeper:environment:end -->'
case "$BRAIN_LANG" in
  pt*) dir_name=Ambiente; L_MACHINE='Máquina'; L_FP='Impressão digital'; L_OS='Sistema'; L_MODEL='Modelo'
       L_BRAIN='Cérebro'; L_DATE='Atualizado em'; L_NONE='(nenhum)'; FRONT='tipo: ambiente'$'\n''criado:' ;;
  *)   dir_name=Environment; L_MACHINE='Machine'; L_FP='Fingerprint'; L_OS='OS'; L_MODEL='Model'
       L_BRAIN='Brain'; L_DATE='Updated on'; L_NONE='(none)'; FRONT='type: environment'$'\n''created:' ;;
esac
dir="$BRAIN/$dir_name"
nl=$'\n'

# --- This machine: id, OS, model (one or two subprocesses per platform) ----------------------
uname_s="$(uname -s 2>/dev/null)"
raw_id="${CONTEXT_KEEPER_MACHINE_ID:-}"; model=""; os=""
case "$uname_s" in
  MINGW*|MSYS*|CYGWIN*)
    [ -n "$raw_id" ] || raw_id="$(MSYS_NO_PATHCONV=1 reg query 'HKLM\SOFTWARE\Microsoft\Cryptography' /v MachineGuid 2>/dev/null | sed -n 's/\r$//; s/.*REG_SZ[[:space:]]*//p')"
    model="$(MSYS_NO_PATHCONV=1 reg query 'HKLM\HARDWARE\DESCRIPTION\System\BIOS' /v SystemProductName 2>/dev/null | sed -n 's/\r$//; s/.*REG_SZ[[:space:]]*//p')"
    build="${uname_s##*-}"; ver=10
    [ "$build" -ge 22000 ] 2>/dev/null && ver=11
    os="Windows $ver (build $build)" ;;
  Darwin)
    [ -n "$raw_id" ] || raw_id="$(ioreg -rd1 -c IOPlatformExpertDevice 2>/dev/null | sed -n 's/.*"IOPlatformUUID" = "\(.*\)"/\1/p')"
    model="$(sysctl -n hw.model 2>/dev/null)"
    os="macOS $(sw_vers -productVersion 2>/dev/null)" ;;
  *)
    [ -n "$raw_id" ] || { IFS= read -r raw_id 2>/dev/null < /etc/machine-id; }
    IFS= read -r model 2>/dev/null < /sys/class/dmi/id/product_name
    while IFS= read -r line; do
      case "$line" in PRETTY_NAME=*) os="${line#PRETTY_NAME=}"; os="${os//\"/}" ;; esac
    done 2>/dev/null < /etc/os-release
    [ -n "$os" ] || os="$uname_s" ;;
esac
host="${HOSTNAME:-$(hostname 2>/dev/null)}"

# Fingerprint: first 12 hex characters of the sha256 of the id. Empty if the id is unknown
# (hashing an empty id would give every such machine the same fingerprint).
fp=""
if [ -n "$raw_id" ]; then
  if command -v sha256sum >/dev/null 2>&1; then h="$(printf '%s' "$raw_id" | sha256sum)"
  else h="$(printf '%s' "$raw_id" | shasum -a 256)"; fi
  fp="${h:0:12}"
fi
unset raw_id

# Plugins (name@marketplace and version) and skills (folder names). Names and versions only.
cdir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
plugins=""
if [ -f "$cdir/plugins/installed_plugins.json" ]; then
  plugins="$(awk '
    { sub(/\r$/, ""); s = s $0 }
    END {
      while (match(s, /"[^"]+@[^"]+"[ \t]*:[ \t]*\[[^]]*/)) {
        e = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        n = e; sub(/^"/, "", n); sub(/".*/, "", n); v = ""
        if (match(e, /"version"[ \t]*:[ \t]*"[^"]*"/)) { v = substr(e, RSTART, RLENGTH); sub(/^.*:[ \t]*"/, "", v); sub(/"$/, "", v) }
        if (!(n in seen)) { seen[n] = 1; print n (v != "" ? " " v : "") }
      }
    }' "$cdir/plugins/installed_plugins.json")"
fi
skills=""
for d in "$cdir/skills"/*/; do
  [ -d "$d" ] || continue
  d="${d%/}"; skills="$skills${d##*/}$nl"
done

# --- Which machine is this ------------------------------------------------------------------
machine=""
if [ -f "$HOME/.context-keeper/config" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in machine=*) machine="${line#machine=}"; machine="${machine%$'\r'}"; break ;; esac
  done < "$HOME/.context-keeper/config"
fi
machine="${machine//[\/\\:*?\"<>|]/}"; machine="${machine// /-}"

notes=()
for f in "$dir"/*.md; do [ -f "$f" ] && notes+=("$f"); done

if [ -z "$machine" ] && [ -n "$fp" ] && [ "${#notes[@]}" -gt 0 ]; then
  found="$(grep -lF -- "$fp" "${notes[@]}" 2>/dev/null)"
  case "$found" in
    ''|*"$nl"*) ;;   # none, or more than one: ask
    # The fingerprint alone is not proof (cloned machines share it): the hostname must match too.
    *) grep -qxF -- "- Hostname: ${host:--}" "$found" && { machine="${found##*/}"; machine="${machine%.md}"; } ;;
  esac
fi

if [ -z "$machine" ]; then
  known=""
  if [ "${#notes[@]}" -gt 0 ]; then
    while IFS='|' read -r n h m o; do
      [ -n "$n" ] && known="$known${known:+; }$n (hostname ${h:--}, ${m:--}, ${o:--})"
    done <<< "$(awk -v s="$START" -v e="$END" '
      { sub(/\r$/, "") }
      $0 == s { on = 1; name = FILENAME; sub(/.*[\/\\]/, "", name); sub(/\.md$/, "", name); host = model = os = ""; next }
      on && $0 == e { on = 0; print name "|" host "|" model "|" os; next }
      on && /^- [^:]+: / { k = substr($0, 3); v = k; sub(/:.*/, "", k); sub(/^[^:]*:[ \t]*/, "", v)
        if (k == "Hostname") host = v; else if (k == "Modelo" || k == "Model") model = v; else if (k == "Sistema" || k == "OS") os = v }
    ' "${notes[@]}")"
  fi
  ck_msg envask "$os" "${host:--}" "${model:--}" "${known:-$(ck_msg envnone)}"; echo
  exit 0
fi

# --- This machine's note: rewrite the block only when it changed ----------------------------
plugin_lines=""; mine=""
while IFS= read -r p; do
  [ -n "$p" ] && { plugin_lines="$plugin_lines- $p$nl"; mine="$mine${p%% *}$nl"; }
done <<< "$plugins"
skill_lines=""
while IFS= read -r p; do
  [ -n "$p" ] && { skill_lines="$skill_lines- $p$nl"; mine="$mine$p$nl"; }
done <<< "$skills"

head_lines="- $L_MACHINE: $machine$nl- $L_FP: ${fp:--}$nl- $L_OS: $os$nl- Hostname: ${host:--}$nl- $L_MODEL: ${model:--}$nl- $L_BRAIN: $BRAIN"
lists="$nl### Plugins$nl$nl${plugin_lines:-- $L_NONE$nl}$nl### Skills$nl$nl${skill_lines:-- $L_NONE$nl}$END"
compare_new="$START$nl$head_lines$nl$lists"

note="$dir/$machine.md"
current=""
[ -f "$note" ] && current="$(awk -v s="$START" -v e="$END" -v d="- $L_DATE:" '
  { sub(/\r$/, "") }
  $0 == s { on = 1 }
  on && index($0, d) != 1 { print }
  $0 == e { on = 0 }' "$note")"

if [ "$current" != "$compare_new" ]; then
  block="$START$nl$head_lines$nl- $L_DATE: $(date +%F)$nl$lists"
  if [ ! -f "$note" ]; then
    mkdir -p "$dir" || exit 0
    printf -- '---\n%s %s\n---\n\n# %s\n\n%s\n' "$FRONT" "$(date +%F)" "$machine" "$block" > "$note"
  else
    # Replace the marked block (or append one). The note is written with LF line endings.
    new="$(ENVBLOCK="$block" awk -v s="$START" -v e="$END" '
      { sub(/\r$/, ""); line[NR] = $0 }
      END {
        eol = ""; nb = split(ENVIRON["ENVBLOCK"], b, "\n")
        for (i = 1; i <= NR; i++) if (line[i] == s) { si = i; break }
        if (si) for (i = si + 1; i <= NR; i++) if (line[i] == e) { ei = i; break }
        for (i = 1; i <= NR; i++) {
          if (ei && i == si) for (j = 1; j <= nb; j++) print b[j] eol
          if (ei && i >= si && i <= ei) continue
          print line[i] eol
        }
        if (!ei) { print eol; for (j = 1; j <= nb; j++) print b[j] eol }
      }' "$note")"
    printf '%s\n' "$new" > "$note"
  fi
fi

# --- Differences with the other machines, reported once per change --------------------------
others=()
# Guarded: an empty array under set -u fails in bash before 4.4 (macOS ships 3.2).
if [ "${#notes[@]}" -gt 0 ]; then
  for f in "${notes[@]}"; do [ "$f" = "$note" ] || others+=("$f"); done
fi
diff_lines=""
[ "${#others[@]}" -gt 0 ] && diff_lines="$(CK_MINE="$mine" awk -v s="$START" -v e="$END" '
  function report(   i, a, b) {
    a = ""; b = ""
    for (i = 1; i <= tn; i++) if (!(t[i] in mine)) a = a (a == "" ? "" : ", ") t[i]
    for (i = 1; i <= n; i++) if (m[i] != "" && !(m[i] in theirs)) b = b (b == "" ? "" : ", ") m[i]
    if (a != "" || b != "") print name "|" a "|" b
  }
  BEGIN { n = split(ENVIRON["CK_MINE"], m, "\n"); for (i = 1; i <= n; i++) if (m[i] != "") mine[m[i]] = 1 }
  { sub(/\r$/, "") }
  $0 == s { on = 1; tn = 0; sec = ""; split("", theirs); name = FILENAME; sub(/.*[\/\\]/, "", name); sub(/\.md$/, "", name); next }
  on && $0 == e { on = 0; report(); next }
  on && /^### / { sec = substr($0, 5); next }
  on && (sec == "Plugins" || sec == "Skills") && /^- [^(]/ {
    it = substr($0, 3); if (sec == "Plugins") sub(/ .*/, "", it)
    if (!(it in theirs)) { theirs[it] = 1; t[++tn] = it }
  }' "${others[@]}")"

state="$BRAIN/.context-keeper/state/environment.diff"
previous=""
[ -f "$state" ] && IFS= read -r -d '' previous < "$state"
if [ "$diff_lines" != "$previous" ]; then
  mkdir -p "$BRAIN/.context-keeper/state" && printf '%s' "$diff_lines" > "$state"
  if [ -n "$diff_lines" ]; then
    parts=""
    while IFS='|' read -r other there here; do
      [ -n "$there" ] && parts="$parts$(ck_msg envthere "$other" "$there")"
      [ -n "$here" ] && parts="$parts$(ck_msg envhere "$other" "$here")"
    done <<< "$diff_lines"
    ck_msg envdiff "$parts"; echo
  fi
fi
exit 0
