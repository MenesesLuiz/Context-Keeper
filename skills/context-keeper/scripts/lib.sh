#!/usr/bin/env bash
# Shared helpers for the context-keeper scripts. Load with: . "$(dirname "$0")/lib.sh"
#
# Where the brain is, in order of priority:
#   1. the argument passed to the script;
#   2. the CONTEXT_KEEPER_BRAIN variable;
#   3. the "brain_path=..." line in ~/.context-keeper/config (written by the skill at setup).
#
# File names and language (they vary per language and in adopted brains):
#   read from <brain>/.context-keeper/config.json ("root", "now", "journal", "language");
#   without a config, known names are detected (BRAIN.md/CEREBRO.md, NOW.md/AGORA.md, Journal/Diario).

ck_resolve_brain() {
  BRAIN="${1:-${CONTEXT_KEEPER_BRAIN:-}}"
  if [ -z "$BRAIN" ] && [ -f "$HOME/.context-keeper/config" ]; then
    BRAIN="$(sed -n 's/^brain_path=//p' "$HOME/.context-keeper/config" | head -n1 | tr -d '\r')"
  fi
  [ -n "$BRAIN" ] && [ -d "$BRAIN" ]
}

# Value of a string key in a simple JSON file: ck_json_value <file> <key>
ck_json_value() {
  sed -n "s/.*\"$2\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$1" 2>/dev/null | head -n1
}

# First name in the list that exists in the brain: ck_first_existing <-f|-d> name...
ck_first_existing() {
  kind="$1"; shift
  for name in "$@"; do
    if [ "$kind" "$BRAIN/$name" ]; then
      # On case-insensitive disks (Windows, macOS) report the name as it is really written.
      real="$(ls -1 "$BRAIN" 2>/dev/null | grep -ixF -- "$name" | head -n1)"
      printf '%s' "${real:-$name}"
      return
    fi
  done
}

ck_load_names() {
  cfg="$BRAIN/.context-keeper/config.json"
  ROOT_FILE=""; NOW_FILE=""; JOURNAL_DIR=""; BRAIN_LANG=""
  if [ -f "$cfg" ]; then
    ROOT_FILE="$(ck_json_value "$cfg" root)"
    NOW_FILE="$(ck_json_value "$cfg" now)"
    JOURNAL_DIR="$(ck_json_value "$cfg" journal)"
    BRAIN_LANG="$(ck_json_value "$cfg" language)"
  fi
  [ -n "$ROOT_FILE" ]   || ROOT_FILE="$(ck_first_existing -f CLAUDE.md Claude.md BRAIN.md CEREBRO.md AGENTS.md)"
  [ -n "$NOW_FILE" ]    || NOW_FILE="$(ck_first_existing -f NOW.md AGORA.md)"
  [ -n "$JOURNAL_DIR" ] || JOURNAL_DIR="$(ck_first_existing -d Journal Diario)"
  if [ -z "$BRAIN_LANG" ]; then
    case "$NOW_FILE$ROOT_FILE$JOURNAL_DIR" in
      *AGORA*|*CEREBRO*|*Diario*) BRAIN_LANG="pt-BR" ;;
      *) BRAIN_LANG="en" ;;
    esac
    # The root is now CLAUDE.md in every language: look at its text as a last resort.
    if [ "$BRAIN_LANG" = "en" ] && [ -n "$ROOT_FILE" ] &&        grep -qiE '(^|[^a-z])(você|não|pasta|projetos|sessão)([^a-z]|$)' "$BRAIN/$ROOT_FILE" 2>/dev/null; then
      BRAIN_LANG="pt-BR"
    fi
  fi
}

# Pattern for possible secrets in notes, shared by brain-lint.sh and sync.sh.
CK_SECRET_RE='((api[_-]?key|secret|senha|password|passwd|token)[[:space:]]*[:=][[:space:]]*[^[:space:]{}]{8,})|(sk-[A-Za-z0-9_-]{20,})|(ghp_[A-Za-z0-9]{20,})|(github_pat_[A-Za-z0-9_]{20,})|(AKIA[0-9A-Z]{16})|(-----BEGIN [A-Z ]*PRIVATE KEY-----)'

# True when the brain's config turns sync on ("sync": { "enabled": true, ... }).
ck_sync_enabled() {
  cfg="$BRAIN/.context-keeper/config.json"
  [ -f "$cfg" ] || return 1
  tr -d '\r\n' < "$cfg" | grep -oE '"sync"[[:space:]]*:[[:space:]]*\{[^}]*\}' | grep -qE '"enabled"[[:space:]]*:[[:space:]]*true'
}

# True when the brain's config says the brain is its own git repository ("git": true), set by
# the skill only when it created the repository or the user agreed to it.
ck_git_enabled() {
  cfg="$BRAIN/.context-keeper/config.json"
  [ -f "$cfg" ] || return 1
  tr -d '\r\n' < "$cfg" | grep -qE '"git"[[:space:]]*:[[:space:]]*true'
}

# True when the brain's config turns the memory of the environment on ("environment": true).
ck_environment_enabled() {
  cfg="$BRAIN/.context-keeper/config.json"
  [ -f "$cfg" ] || return 1
  tr -d '\r\n' < "$cfg" | grep -qE '"environment"[[:space:]]*:[[:space:]]*true'
}

# Hook messages in the brain's language: ck_msg <key> [one value per %s]
ck_msg() {
  case "$BRAIN_LANG" in
    pt*)
      case "$1" in
        title)      fmt='# Segundo cérebro (%s)' ;;
        compacted)  fmt='O contexto desta sessão acabou de ser compactado. Retome pelo %s abaixo e, se precisar de detalhes, pelo índice do assunto. Se o trabalho feito antes da compactação ainda não estiver registrado, faça um checkpoint.' ;;
        rules)      fmt='Regras e protocolo de alimentação: %s' ;;
        journal)    fmt='## Última entrada do diário (%s)' ;;
        map)        fmt='O mapa do cérebro (seção Atual do %s) foi atualizado com as pastas reais. Use-o para localizar áreas e projetos:' ;;
        nodesc)     fmt='Pastas sem descrição no mapa:%s. Quando o assunto surgir, proponha ao usuário uma descrição de uma linha (campo descricao: no Indice.md da pasta).' ;;
        synced)     fmt='Mudanças baixadas do GitHub (feitas em outra máquina) nestes arquivos: %s' ;;
        syncfail)   fmt='A sincronização do cérebro com o GitHub falhou: %s. Avise o usuário em uma linha e sugira /context-keeper:sync depois de resolver.' ;;
        commitfail) fmt='O commit local do cérebro falhou: %s. Avise o usuário em uma linha; o próximo checkpoint tenta de novo.' ;;
        envask)     fmt='Memória do ambiente: não sei qual máquina é esta (sistema %s, hostname %s, modelo %s). Máquinas conhecidas: %s. Compare com elas; o hostname é só uma pista, nunca prova. Se não tiver certeza, pergunte ao usuário qual destas máquinas é esta, ou que nome novo dar a ela (curto, sem espaços nem acentos). Depois grave a linha machine=<nome> em ~/.context-keeper/config.' ;;
        envnone)    fmt='nenhuma' ;;
        envdiff)    fmt='Memória do ambiente, plugins e skills diferentes entre as máquinas.%s Proponha ao usuário instalar o que faltar; nunca instale sozinho.' ;;
        envthere)   fmt=' Em %s e não aqui: %s.' ;;
        envhere)    fmt=' Aqui e não em %s: %s.' ;;
        prompt)     fmt='Segundo cérebro: a mensagem cita "%s" (índice: %s).' ;;
        checkpoint) fmt='Checkpoint do segundo cérebro: esta conversa cresceu bastante desde o último registro. Antes de encerrar, faça um checkpoint seguindo o protocolo de alimentação de %s (decisões, Estado atual dos assuntos tocados, arquivo de estado atual, preferências e uma entrada no diário). Se nada relevante aconteceu desde o último checkpoint, diga isso em uma linha e encerre.' ;;
      esac ;;
    *)
      case "$1" in
        title)      fmt='# Second brain (%s)' ;;
        compacted)  fmt="This session's context was just compacted. Resume from %s below and, for details, from the subject's index note. If the work done before the compaction is not recorded yet, run a checkpoint." ;;
        rules)      fmt='Rules and feeding protocol: %s' ;;
        journal)    fmt='## Latest journal entry (%s)' ;;
        map)        fmt="The brain's map (the current map section of %s) was updated from the real folders. Use it to find areas and projects:" ;;
        nodesc)     fmt='Folders without a description in the map:%s. When the subject comes up, propose a one-line description to the user (description: field in the folder index note).' ;;
        synced)     fmt='Changes pulled from GitHub (made on another machine) in these files: %s' ;;
        syncfail)   fmt='Syncing the brain with GitHub failed: %s. Tell the user in one line and suggest /context-keeper:sync once it is fixed.' ;;
        commitfail) fmt="The brain's local commit failed: %s. Tell the user in one line; the next checkpoint tries again." ;;
        envask)     fmt="Memory of the environment: this machine is not identified yet (OS %s, hostname %s, model %s). Known machines: %s. Compare them; the hostname is only a hint, never proof. If you are not sure, ask the user which of these machines this is, or what new name to give it (short, no spaces or accents). Then write the line machine=<name> in ~/.context-keeper/config." ;;
        envnone)    fmt='none' ;;
        envdiff)    fmt='Memory of the environment, plugins and skills differ between machines.%s Propose installing what is missing to the user; never install on your own.' ;;
        envthere)   fmt=' On %s but not here: %s.' ;;
        envhere)    fmt=' Here but not on %s: %s.' ;;
        prompt)     fmt='Second brain: the message mentions "%s" (index: %s).' ;;
        checkpoint) fmt='Second brain checkpoint: this conversation has grown a lot since the last save. Before finishing, run a checkpoint following the feeding protocol in %s (decisions, current state of the subjects touched, the current-state file, preferences and a journal entry). If nothing relevant happened since the last checkpoint, say so in one line and stop.' ;;
      esac ;;
  esac
  shift
  printf "$fmt" "$@"
}
