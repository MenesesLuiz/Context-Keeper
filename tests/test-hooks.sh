#!/usr/bin/env bash
# Tests for the hook and helper scripts. Plain bash, temp folders only; the brain path is
# always passed explicitly, and HOME points to a temp folder, so the real ~/.context-keeper and
# ~/.claude are never read or written.
#
# Usage: bash tests/test-hooks.sh     (prints ok/FAIL per case, exits non-zero on failure)

set -u
SCRIPTS="$(cd "$(dirname "$0")/../skills/context-keeper/scripts" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home"
mkdir -p "$HOME"
passed=0; failed=0

check() {  # check <name> <command...>
  name="$1"; shift
  if "$@"; then echo "ok   $name"; passed=$((passed + 1)); else echo "FAIL $name"; failed=$((failed + 1)); fi
}

# A minimal brain: root file, now file, config with sync off. make_brain <name> [git: true|false]
make_brain() {
  b="$TMP/$1"
  mkdir -p "$b/.context-keeper" "$b/Folder"
  printf '# Brain\n' > "$b/CLAUDE.md"
  printf -- '---\nupdated: %s\n---\n# Now\n' "$(date +%F)" > "$b/NOW.md"
  printf '{ "root": "CLAUDE.md", "now": "NOW.md", "git": %s, "sync": { "enabled": false } }\n' "${2:-false}" > "$b/.context-keeper/config.json"
  printf '%s' "$b"
}

# Turns a folder into a git repository with a first commit (identity set locally).
# make_git <folder> [gitignore: yes|no]
make_git() {
  git -C "$1" init -q
  git -C "$1" config core.autocrlf false
  git -C "$1" config core.quotePath true   # the default, set so the accent test does not depend on the machine
  git -C "$1" config user.name "Test"
  git -C "$1" config user.email "test@example.com"
  [ "${2:-yes}" = yes ] && printf '.context-keeper/state/\n' > "$1/.gitignore"
  git -C "$1" add -A && git -C "$1" commit -qm "first"
}
commits() { git -C "$1" rev-list --count HEAD; }

transcript="$TMP/transcript.jsonl"
printf '{"message":{"usage":{"input_tokens":1000,"cache_read_input_tokens":0,"cache_creation_input_tokens":0}}}\n' > "$transcript"
# Runs the Stop hook twice around a checkpoint (the now file changes after the baseline).
# stop_after_checkpoint <brain> <session>; prints the output of the second run.
stop_after_checkpoint() {
  stdin="{\"session_id\":\"$2\",\"transcript_path\":\"$transcript\"}"
  printf '%s' "$stdin" | bash "$SCRIPTS/checkpoint-stop.sh" "$1" >/dev/null 2>&1
  touch -t 202001010000 "$1/.context-keeper/state/$2.checkpoint"   # the baseline predates the checkpoint
  printf 'checkpoint\n' >> "$1/NOW.md"
  printf '%s' "$stdin" | bash "$SCRIPTS/checkpoint-stop.sh" "$1" 2>&1
}

# --- brain-lint: wikilink with an escaped alias pipe inside a table ---------------------------
b="$(make_brain lint)"
printf -- '---\nupdated: %s\n---\n| Link |\n|---|\n| [[Folder/Note\\|Name]] |\n| [[Folder/Missing\\|Gone]] |\n' "$(date +%F)" > "$b/Table.md"
printf -- '---\nupdated: %s\n---\n# Note\n' "$(date +%F)" > "$b/Folder/Note.md"
lint="$(bash "$SCRIPTS/brain-lint.sh" "$b" 2>&1)"
check "lint: [[Folder/Note\\|Name]] is not broken when Note.md exists" \
  eval '! printf "%s\n" "$lint" | grep -q "\[\[Note"'
check "lint: [[Folder/Missing\\|Gone]] is still reported" \
  eval 'printf "%s\n" "$lint" | grep -Fq "Table.md → [[Missing]]"'

# --- sync.sh commit with sync off and "git": true --------------------------------------------
b="$(make_brain commit true)"; make_git "$b"
before="$(commits "$b")"
printf 'changed\n' >> "$b/NOW.md"
out="$(bash "$SCRIPTS/sync.sh" "$b" commit 2>&1)"
check "sync commit (sync off, git true): commits a changed note" \
  eval '[ "$(commits "$b")" = $((before + 1)) ] && [ -z "$(git -C "$b" status --porcelain)" ] && [ "$out" = "sync: committed" ]'
check "sync commit: local commit message is 'context-keeper: checkpoint ...'" \
  eval 'git -C "$b" log -1 --format=%s | grep -q "^context-keeper: checkpoint "'
out="$(bash "$SCRIPTS/sync.sh" "$b" commit 2>&1)"
check "sync commit: nothing to commit" eval '[ "$out" = "sync: nothing to commit" ]'

# --- sync.sh commit refuses without "git": true (adopt mode: the .git may be the user's) -----
b="$(make_brain adopt false)"; make_git "$b"
before="$(commits "$b")"
printf 'changed\n' >> "$b/NOW.md"
bash "$SCRIPTS/sync.sh" "$b" commit > "$TMP/out" 2>&1; code=$?
check "sync commit (git false, sync off): refuses quietly, commits nothing" \
  eval '[ "$code" = 0 ] && [ "$(cat "$TMP/out")" = "sync: local commits off" ] && [ "$(commits "$b")" = "$before" ]'

# --- sync.sh commit refuses a possible secret ------------------------------------------------
b="$(make_brain secret true)"; make_git "$b"
before="$(commits "$b")"
printf 'api_key = abcdefgh12345678\n' > "$b/Folder/Keys.md"
bash "$SCRIPTS/sync.sh" "$b" commit >/dev/null 2>&1; code=$?
check "sync commit: refuses a possible secret in a note and commits nothing" \
  eval '[ "$code" != 0 ] && [ "$(commits "$b")" = "$before" ] && [ -z "$(git -C "$b" diff --cached --name-only)" ]'
check "sync commit: failure recorded in sync.failed without the value" \
  eval 'grep -q "Folder/Keys.md:1" "$b/.context-keeper/state/sync.failed" && ! grep -q abcdefgh "$b/.context-keeper/state/sync.failed"'

# Any text file, not only notes (an app's .env inside the brain).
b="$(make_brain envfile true)"; make_git "$b"
before="$(commits "$b")"
mkdir -p "$b/app"; printf 'API_KEY=abcdefgh12345678\n' > "$b/app/.env"
bash "$SCRIPTS/sync.sh" "$b" commit >/dev/null 2>&1; code=$?
check "sync commit: refuses a possible secret in app/.env (not a note)" \
  eval '[ "$code" != 0 ] && [ "$(commits "$b")" = "$before" ] && grep -q "app/.env:1" "$b/.context-keeper/state/sync.failed"'

# A PEM private key.
b="$(make_brain pem true)"; make_git "$b"
before="$(commits "$b")"
printf -- '-----BEGIN OPENSSH PRIVATE KEY-----\nabc\n' > "$b/Folder/id_key.txt"
bash "$SCRIPTS/sync.sh" "$b" commit >/dev/null 2>&1; code=$?
check "sync commit: refuses a PEM private key" \
  eval '[ "$code" != 0 ] && [ "$(commits "$b")" = "$before" ] && grep -q "Folder/id_key.txt:1" "$b/.context-keeper/state/sync.failed"'

# Paths with accents (git quotes them by default).
b="$(make_brain accent true)"; make_git "$b"
before="$(commits "$b")"
mkdir -p "$b/Anotações"; printf 'senha: abcdefgh12345678\n' > "$b/Anotações/Chaves.md"
bash "$SCRIPTS/sync.sh" "$b" commit >/dev/null 2>&1; code=$?
check "sync commit: refuses a possible secret in Anotações/Chaves.md" \
  eval '[ "$code" != 0 ] && [ "$(commits "$b")" = "$before" ] && grep -q "Anotações/Chaves.md:1" "$b/.context-keeper/state/sync.failed"'

# --- sync.sh commit never commits .context-keeper/state, even without .gitignore -------------
b="$(make_brain state true)"; make_git "$b" no
printf 'changed\n' >> "$b/NOW.md"
bash "$SCRIPTS/sync.sh" "$b" commit >/dev/null 2>&1   # writes sync.log in state/
out="$(bash "$SCRIPTS/sync.sh" "$b" commit 2>&1)"
check "sync commit (no .gitignore): state/ is not committed and alone is not a change" \
  eval '[ "$out" = "sync: nothing to commit" ] && [ -z "$(git -C "$b" ls-files .context-keeper/state)" ]'

# --- sync.sh other actions still respect sync off --------------------------------------------
out="$(bash "$SCRIPTS/sync.sh" "$b" push 2>&1)"
check "sync push (sync off): does nothing" eval 'case "$out" in "sync: off"*) true ;; *) false ;; esac'

# --- sync.sh push with sync on still commits (shared code) and pushes to a local remote -------
b="$(make_brain push)"; make_git "$b"
printf '{ "root": "CLAUDE.md", "now": "NOW.md", "git": true, "sync": { "enabled": true } }\n' > "$b/.context-keeper/config.json"
git init -q --bare "$TMP/remote.git"
git -C "$b" remote add origin "$TMP/remote.git"
printf 'pushed\n' >> "$b/NOW.md"
out="$(bash "$SCRIPTS/sync.sh" "$b" push 2>&1)"
check "sync push (sync on): commits and pushes" \
  eval 'printf "%s\n" "$out" | grep -q "^sync: pushed" && [ "$(git -C "$TMP/remote.git" rev-list --count --all)" = "$(commits "$b")" ]'
check "sync push: commit message is still 'context-keeper: sync ...'" \
  eval 'git -C "$b" log -1 --format=%s | grep -q "^context-keeper: sync "'

# --- Stop hook -------------------------------------------------------------------------------
b="$(make_brain stop true)"; make_git "$b"
stdin="{\"session_id\":\"first\",\"transcript_path\":\"$transcript\"}"
out="$(printf '%s' "$stdin" | bash "$SCRIPTS/checkpoint-stop.sh" "$b" 2>&1)"
check "stop hook: first stop only records the baseline, silently" \
  eval '[ -z "$out" ] && [ -f "$b/.context-keeper/state/first.checkpoint" ]'

before="$(commits "$b")"
out="$(stop_after_checkpoint "$b" s1)"
check "stop hook (sync off, git true): commits after the now file changes, silently" \
  eval '[ -z "$out" ] && [ "$(commits "$b")" = $((before + 1)) ] && git -C "$b" log -1 --format=%s | grep -q "^context-keeper: checkpoint "'

# Adopt mode: the folder is the user's own repository ("git": false), with an app secret in it.
b="$(make_brain adoptstop false)"; make_git "$b"
mkdir -p "$b/app"; printf 'API_KEY=abcdefgh12345678\n' > "$b/app/.env"
before="$(commits "$b")"
out="$(stop_after_checkpoint "$b" s2)"
check "stop hook (git false, .git present): never commits the user's repository" \
  eval '[ -z "$out" ] && [ "$(commits "$b")" = "$before" ] && [ -z "$(git -C "$b" ls-files app)" ] && [ ! -f "$b/.context-keeper/state/sync.failed" ]'

b="$(make_brain nogit)"
out="$(stop_after_checkpoint "$b" s3)"
check "stop hook (sync off, no git): silent, no repository created" \
  eval '[ -z "$out" ] && [ ! -d "$b/.git" ] && [ ! -f "$b/.context-keeper/state/sync.failed" ]'

# --- Start hook: the failure message is chosen by the failure text, not the sync state ------
b="$(make_brain startfail)"
mkdir -p "$b/.context-keeper/state"
printf 'commit blocked: possible secret in Folder/Keys.md:1\n' > "$b/.context-keeper/state/sync.failed"
out="$(printf '{"source":"startup"}' | bash "$SCRIPTS/session-start.sh" "$b" 2>&1)"
check "start hook: a 'commit ...' failure is reported as a local commit failure" \
  eval 'printf "%s" "$out" | grep -q "local commit failed" && ! printf "%s" "$out" | grep -q GitHub'
printf 'push failed (offline, or git is not signed in to GitHub)\n' > "$b/.context-keeper/state/sync.failed"
out="$(printf '{"source":"startup"}' | bash "$SCRIPTS/session-start.sh" "$b" 2>&1)"
check "start hook: any other failure is reported as a sync failure (even with sync off)" \
  eval 'printf "%s" "$out" | grep -q "Syncing the brain with GitHub failed" && ! printf "%s" "$out" | grep -q "local commit failed"'

# --- environment.sh: memory of the environment -------------------------------------------------
mkdir -p "$HOME/.claude/plugins" "$HOME/.claude/skills/alpha" "$HOME/.context-keeper"
printf '{"version":2,"plugins":{"tool@market":[{"scope":"user","version":"1.0.0"}]}}\n' > "$HOME/.claude/plugins/installed_plugins.json"
set_machine() { printf 'brain_path=/nowhere\n%s\n' "${1:+machine=$1}" > "$HOME/.context-keeper/config"; }
envsh() { CONTEXT_KEEPER_MACHINE_ID="$1" bash "$SCRIPTS/environment.sh" "$2" 2>&1; }
listing() { (cd "$1" && find . | sort); }

b="$(make_brain envoff)"; set_machine Notebook
out="$(printf '{"source":"startup"}' | bash "$SCRIPTS/session-start.sh" "$b" 2>&1)$(envsh id-notebook-0001 "$b")"
check "environment: off by default (no folder, no output)" \
  eval '[ -z "$out" ] && [ ! -d "$b/Ambiente" ] && [ ! -d "$b/Environment" ]'

b="$(make_brain env)"
printf '{ "root": "CLAUDE.md", "now": "NOW.md", "language": "pt-BR", "environment": true, "sync": { "enabled": false } }\n' > "$b/.context-keeper/config.json"
note="$b/Ambiente/Notebook.md"
out="$(envsh id-notebook-0001 "$b")"
check "environment: machine= creates Ambiente/<Machine>.md with the block, silently" \
  eval '[ -z "$out" ] && head -n1 "$note" | grep -qx -- "---" && grep -qx "<!-- context-keeper:environment:start -->" "$note" &&
        grep -qx "<!-- context-keeper:environment:end -->" "$note" && grep -qx -- "- Máquina: Notebook" "$note" &&
        grep -qx -- "- tool@market 1.0.0" "$note" && grep -qx -- "- alpha" "$note"'
fp="$(printf '%s' id-notebook-0001 | { sha256sum 2>/dev/null || shasum -a 256; } | cut -c1-12)"
check "environment: fingerprint stored, raw machine id never in the brain" \
  eval 'grep -qx -- "- Impressão digital: $fp" "$note" && ! grep -rqF id-notebook-0001 "$b"'

sed -i.bak 's/^- Atualizado em: .*/- Atualizado em: 2020-01-01/' "$note" && rm -f "$note.bak"
envsh id-notebook-0001 "$b" >/dev/null
check "environment: unchanged block is not rewritten (old date kept)" grep -qx -- "- Atualizado em: 2020-01-01" "$note"

printf 'Minha anotação fora do bloco.\n' >> "$note"
mkdir -p "$HOME/.claude/skills/beta"
envsh id-notebook-0001 "$b" >/dev/null
check "environment: changed block is rewritten, text outside the markers kept" \
  eval 'grep -qx -- "- beta" "$note" && grep -qx "Minha anotação fora do bloco." "$note" && ! grep -q 2020-01-01 "$note"'

set_machine ""; mkdir -p "$HOME/.claude/skills/gamma"
out="$(envsh id-notebook-0001 "$b")"
check "environment: no machine=, fingerprint in one note identifies it silently" \
  eval '[ -z "$out" ] && grep -qx -- "- gamma" "$note" && [ "$(ls "$b/Ambiente")" = Notebook.md ]'

sed -i.bak 's/^- Hostname: .*/- Hostname: outra-maquina/' "$note" && rm -f "$note.bak"
before="$(listing "$b")"
out="$(envsh id-notebook-0001 "$b")"
check "environment: same fingerprint but another hostname (cloned machine) asks, writes nothing" \
  eval 'printf "%s" "$out" | grep -q "não sei qual máquina é esta" && [ "$(listing "$b")" = "$before" ]'
set_machine Notebook; envsh id-notebook-0001 "$b" >/dev/null; set_machine ""

before="$(listing "$b")"
out="$(envsh id-unknown-0002 "$b")"
check "environment: unknown machine prints the ask with the known machines, writes nothing" \
  eval 'printf "%s" "$out" | grep -q "não sei qual máquina é esta" && printf "%s" "$out" | grep -q "Notebook (hostname " &&
        printf "%s" "$out" | grep -q "machine=<nome>" && [ "$(listing "$b")" = "$before" ]'

out="$(printf '{"source":"startup"}' | bash "$SCRIPTS/session-start.sh" "$b" 2>&1 | grep "Memória do ambiente")"
check "environment: session-start passes the message on" eval '[ -n "$out" ]'

set_machine Desktop; rm -rf "$HOME/.claude/skills/alpha"
out="$(envsh id-desktop-0003 "$b")"
check "environment: difference with the other machine printed in one line" \
  eval '[ "$(printf "%s\n" "$out" | wc -l | tr -d " ")" = 1 ] && printf "%s" "$out" | grep -q "Em Notebook e não aqui: alpha\." && [ -f "$b/Ambiente/Desktop.md" ]'
out="$(envsh id-desktop-0003 "$b")"
check "environment: same difference not printed again" eval '[ -z "$out" ]'

# --- prompt-context.sh: context per message ----------------------------------------------------
b="$(make_brain prompt)"
for f in Projetos Inbox 1-Projetos Projetos/Site-Turma-ES Projetos/Configurações Projetos/Lab Projetos/Jardim; do
  mkdir -p "$b/$f"
  printf -- '---\ndescricao: x\n---\n# X\n\n## Visão geral\n\nfora\n\n## Estado atual\n\n- Fase "2"\tcom tab e \\ barra.\n\n### Detalhe\n\ndentro\n\n## Próximos passos\n\n- depois\n' > "$b/$f/Indice.md"
done
mkdir -p "$b/Projetos/Sem-Indice"
prompt_hook() {  # prompt_hook <session> <prompt as JSON string content>
  printf '{"session_id":"%s","transcript_path":"C:\\\\x\\\\y.jsonl","cwd":"C:\\\\Projetos\\\\Jardim","prompt":"%s","hook_event_name":"UserPromptSubmit"}' "$1" "$2" |
    bash "$SCRIPTS/prompt-context.sh" "$b" 2>&1
}
out="$(prompt_hook p1 'vamos ver o \"site turma es\" e as configuracoes\nok')"
check "prompt: names matched without accents, hyphen as space, case ignored" \
  eval 'printf "%s" "$out" | grep -q "Site-Turma-ES/Indice.md" && printf "%s" "$out" | grep -q "Configurações/Indice.md"'
check "prompt: injects the Estado atual section only (subsection kept, next section left out)" \
  eval 'printf "%s" "$out" | grep -q "## Estado atual" && printf "%s" "$out" | grep -q "dentro" && ! printf "%s" "$out" | grep -q "fora\|depois"'
if python -c 'print(1)' >/dev/null 2>&1; then
  check "prompt: output is valid JSON (python)" eval 'printf "%s" "$out" | PYTHONIOENCODING=utf-8 python -c "import json,sys; d=json.load(sys.stdin); assert d[\"hookSpecificOutput\"][\"hookEventName\"]==\"UserPromptSubmit\""'
else
  check "prompt: output looks like valid JSON (grep)" \
    eval 'printf "%s" "$out" | grep -q "^{\"hookSpecificOutput\":{\"hookEventName\":\"UserPromptSubmit\",\"additionalContext\":\".*\"}}$" && printf "%s" "$out" | grep -qF "\\\"2\\\"\\tcom tab e \\\\ barra"'
fi
out="$(prompt_hook p1 'de novo o site-turma-es')"
check "prompt: second mention in the same session injects nothing" eval '[ -z "$out" ]'
out="$(prompt_hook p2 'CONFIGURAÇÕES')"
check "prompt: accented uppercase name matches in a new session" eval 'printf "%s" "$out" | grep -q "Configurações/Indice.md"'
out="$(prompt_hook p3 'nada a ver com nada, so o site da turma')"
check "prompt: no match prints nothing (paths in cwd/transcript ignored)" eval '[ -z "$out" ]'
out="$(prompt_hook p4 'veja projetos, 1-projetos e o inbox')"
check "prompt: generic structure names never match" eval '[ -z "$out" ]'
out="$(prompt_hook p5 'o lab precisa de ajuda')"
check "prompt: names shorter than 4 letters never match" eval '[ -z "$out" ]'
out="$(prompt_hook p6 'jardim, configuracoes e site turma es')"
check "prompt: more than 2 folders in one message injects nothing" eval '[ -z "$out" ] && [ ! -f "$b/.context-keeper/state/p6.prompt" ]'

printf -- '---\n---\n## Estado atual\n\n- antes\rdepois do CR solto\n' > "$b/Projetos/Jardim/Indice.md"
out="$(prompt_hook p7 'o jardim')"
check "prompt: a lone CR inside a note never reaches the JSON" \
  eval 'printf "%s" "$out" | grep -q "antesdepois do CR solto" && ! printf "%s" "$out" | grep -q $'"'"'\r'"'"''

long="$(head -c 600000 /dev/zero | tr '\0' 'x')"
start=$SECONDS
out="$(prompt_hook p8 "$long o jardim")"
check "prompt: a 600 KB message is cut, not slow (under 3 s), and prints nothing" \
  eval '[ -z "$out" ] && [ $((SECONDS - start)) -lt 3 ]'

echo
echo "passed: $passed, failed: $failed"
[ "$failed" = 0 ]
