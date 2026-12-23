#!/usr/bin/env bash
# Rebuilds the map section of the brain's root file (CLAUDE.md) from the real folders, so the
# AI can find any area or project by reading one file instead of exploring folders.
#
# Usage: update-map.sh [brain-folder] [--check]
#   (no flag)  rewrites only the part between the map markers and reports what changed
#   --check    changes nothing; exits 1 if the map is outdated or the markers are missing
#
# The map goes two levels deep (Area/Project/). Each line says what the folder is, taken from
# the "descricao:" or "description:" field in the frontmatter of the folder's index note
# (Indice.md, Index.md or README.md). Core folders have built-in descriptions; anything else
# shows "(sem descrição)" / "(no description)" until someone writes one.
#
# Markers in the root file (the skill adds them at setup):
#   <!-- context-keeper:map:start -->
#   <!-- context-keeper:map:end -->

set -u
. "$(dirname "$0")/lib.sh"

brain_arg=""; check=0
for a in "$@"; do
  case "$a" in --check) check=1 ;; *) brain_arg="$a" ;; esac
done
ck_resolve_brain "$brain_arg" || { echo "map: no brain found" >&2; exit 2; }
ck_load_names
[ -n "$ROOT_FILE" ] || { echo "map: no root file (CLAUDE.md) in $BRAIN" >&2; exit 2; }
root="$BRAIN/$ROOT_FILE"
START='<!-- context-keeper:map:start -->'
END='<!-- context-keeper:map:end -->'

# Built-in descriptions for core folders and files, in the brain's language. Sets $bd (empty when
# there is none); called directly, not in $(...), so it costs no subshell.
builtin_desc() {
  bd=""
  case "$BRAIN_LANG" in
    pt*)
      case "$1" in
        "$ROOT_FILE") bd="este arquivo: regras, navegação e mapa" ;;
        AGORA.md|NOW.md) bd="estado atual: foco e pendências (lido sob demanda)" ;;
        AGENTS.md) bd="aponta outras IAs para o $ROOT_FILE" ;;
        Perfil|Profile) bd="quem é o usuário e como gosta que a IA trabalhe" ;;
        Diario|Journal) bd="uma entrada por sessão relevante (AAAA-MM-DD.md)" ;;
        Inbox) bd="capturas rápidas ainda não classificadas" ;;
        Templates) bd="modelos de nota" ;;
        Arquivo|Archive|4-Arquivo|4-Archive) bd="o que foi concluído ou abandonado" ;;
        Projetos|Projects|1-Projetos|1-Projects) bd="uma pasta por projeto" ;;
        Areas|2-Areas) bd="responsabilidades contínuas, sem prazo de término" ;;
        Recursos|Resources|3-Recursos|3-Resources) bd="temas de interesse e material de referência" ;;
        Pesquisa|Research) bd="estudos úteis para mais de um projeto" ;;
        Ambiente|Environment) bd="uma nota por máquina: sistema, plugins e skills" ;;
      esac ;;
    *)
      case "$1" in
        "$ROOT_FILE") bd="this file: rules, navigation and map" ;;
        NOW.md|AGORA.md) bd="current state: focus and open items (read on demand)" ;;
        AGENTS.md) bd="points other AIs to $ROOT_FILE" ;;
        Profile|Perfil) bd="who the user is and how they like the AI to work" ;;
        Journal|Diario) bd="one entry per relevant session (YYYY-MM-DD.md)" ;;
        Inbox) bd="quick captures not yet sorted" ;;
        Templates) bd="note templates" ;;
        Archive|Arquivo|4-Archive|4-Arquivo) bd="finished or abandoned work" ;;
        Projects|Projetos|1-Projects|1-Projetos) bd="one folder per project" ;;
        Areas|2-Areas) bd="ongoing responsibilities with no end date" ;;
        Resources|Recursos|3-Resources|3-Recursos) bd="topics of interest and reference material" ;;
        Research|Pesquisa) bd="research useful to more than one project" ;;
        Environment|Ambiente) bd="one note per machine: OS, plugins and skills" ;;
      esac ;;
  esac
}

case "$BRAIN_LANG" in pt*) no_desc="(sem descrição)" ;; *) no_desc="(no description)" ;; esac

# Folders two levels deep (Area/Project), skipping hidden, dependency and build folders. Bash
# globs and builtins only: on Git Bash every subprocess costs tens of milliseconds.
#
# With sync on, empty folders are left out: git does not carry them to the other machines, so
# listing them would make each machine write a different map. They appear once they hold a file.
# A regular file right inside the folder settles it; only otherwise does find search deeper.
sync_on=0; ck_sync_enabled && sync_on=1
skipped() { case "$1" in node_modules|venv|dist|build|vendor|target|__pycache__) return 0 ;; esac; return 1; }
has_file() {
  for f in "$1"/* "$1"/.[!.]* "$1"/..?*; do
    [ -f "$f" ] && [ ! -L "$f" ] && return 0
  done
  [ -n "$(find "$1" -type f -print -quit 2>/dev/null)" ]
}
dirs=""
for d in "$BRAIN"/*/; do
  [ -d "$d" ] || continue
  d="${d%/}"; n="${d##*/}"
  skipped "$n" && continue
  if [ "$sync_on" = 1 ] && ! has_file "$d"; then continue; fi
  dirs="$dirs$n"$'\n'
  for c in "$d"/*/; do
    [ -d "$c" ] || continue
    c="${c%/}"; cn="${c##*/}"
    skipped "$cn" && continue
    if [ "$sync_on" = 1 ] && ! has_file "$c"; then continue; fi
    dirs="$dirs$n/$cn"$'\n'
  done
done
# One sort for both levels: the order of the top folders among themselves, and of the children
# of one folder among themselves, is the same as sorting each group alone.
dirs="$(printf '%s' "$dirs" | sort)"

# Root-level files, without case-insensitive duplicates (CLAUDE.md and Claude.md are one file
# on Windows and macOS).
top_files=()
shopt -s nocasematch
for f in "$ROOT_FILE" "$NOW_FILE" AGENTS.md; do
  [ -n "$f" ] && [ -f "$BRAIN/$f" ] || continue
  dup=0
  for g in ${top_files[@]+"${top_files[@]}"}; do [[ "$f" == "$g" ]] && dup=1; done
  [ "$dup" = 0 ] && top_files+=("$f")
done
shopt -u nocasematch
tops=()
while IFS= read -r d; do
  case "$d" in ''|*/*) ;; *) tops+=("$d") ;; esac
done <<< "$dirs"

# Rows: label (tree prefix + name), folder path (empty for files) and name.
labels=(); rels=(); names=()
count=$(( ${#top_files[@]} + ${#tops[@]} )); i=0
for item in ${top_files[@]+"${top_files[@]}"} ${tops[@]+"${tops[@]}"}; do
  i=$((i + 1))
  if [ "$i" -eq "$count" ]; then branch="└── "; pad="    "; else branch="├── "; pad="│   "; fi
  if [ "$i" -le "${#top_files[@]}" ]; then
    labels+=("$branch$item"); rels+=(""); names+=("$item")
    continue
  fi
  labels+=("$branch$item/"); rels+=("$item"); names+=("$item")
  children=()
  while IFS= read -r d; do
    case "$d" in "$item"/*) children+=("${d#"$item"/}") ;; esac
  done <<< "$dirs"
  j=0
  for child in ${children[@]+"${children[@]}"}; do
    j=$((j + 1))
    if [ "$j" -eq "${#children[@]}" ]; then cb="└── "; else cb="├── "; fi
    labels+=("$pad$cb$child/"); rels+=("$item/$child"); names+=("$child")
  done
done

# Descriptions of all folders in one awk pass: for each folder, the "descricao:" or
# "description:" field in the frontmatter of the first index note (Indice.md, Index.md,
# README.md) that has a usable one. A template copied into a folder (e.g. Templates/Indice.md)
# still has its {{placeholder}} and does not count. One output line per folder, "|" first so
# empty lines survive $(...).
folder_list=""
for r in "${rels[@]}"; do [ -n "$r" ] && folder_list="$folder_list$r"$'\n'; done
descs_raw="$(printf '%s' "$folder_list" | CK_BRAIN="$BRAIN" awk '
  BEGIN { brain = ENVIRON["CK_BRAIN"]; split("Indice.md Index.md README.md", idx, " ") }
  {
    d = ""
    for (k = 1; k <= 3 && d == ""; k++) {
      f = brain "/" $0 "/" idx[k]; n = 0; found = 0
      while ((getline line < f) > 0) {
        n++; gsub(/\r/, "", line)
        if (n == 1) { if (line != "---") break; continue }
        if (line == "---") break
        if (line ~ /^(descricao|description):/) { found = 1; d = line; break }
      }
      close(f)
      if (!found) { d = ""; continue }
      sub(/^(descricao|description):[[:space:]]*/, "", d)
      sub(/^["\047]/, "", d); sub(/["\047]$/, "", d)
      if (index(d, "{{")) d = ""
    }
    print "|" d
  }')"

descs=(); folder_descs=(); missing=""; k=0
while IFS= read -r line; do folder_descs+=("${line#|}"); done <<< "$descs_raw"
for r in "${rels[@]}"; do
  if [ -z "$r" ]; then
    builtin_desc "${names[${#descs[@]}]}"; descs+=("$bd")
    continue
  fi
  d="${folder_descs[$k]-}"; k=$((k + 1))
  [ -n "$d" ] || { builtin_desc "${names[${#descs[@]}]}"; d="$bd"; }
  [ -n "$d" ] || { d="$no_desc"; missing="$missing $r/"; }
  descs+=("$d")
done

# Render with the descriptions aligned, in one awk pass in the C locale. Columns are bytes, with
# each tree character (3 bytes) counted as one.
brain_name="$(ck_json_value "$BRAIN/.context-keeper/config.json" name)"
[ -n "$brain_name" ] || brain_name="$(basename "$BRAIN")"
rows=""
for k in "${!labels[@]}"; do rows="$rows${labels[$k]}"$'\037'"${descs[$k]}"$'\n'; done
rows="$(printf '%s' "$rows" | LC_ALL=C awk '
  BEGIN { FS = "\037" }
  { label[NR] = $1; desc[NR] = $2; c = $1; gsub(/├|└|│|─/, "x", c); cols[NR] = length(c); if (cols[NR] > w) w = cols[NR] }
  END { for (i = 1; i <= NR; i++) { s = ""; for (j = cols[i]; j < w + 2; j++) s = s " "; print label[i] s "← " desc[i] } }')"
# The top line uses the brain's name from config.json ("name"), so every synced machine writes the
# same map even if the folder has another name there; the folder name is only a fallback.
block="$START"$'\n''```'$'\n'"$brain_name/"$'\n'"$rows"$'\n''```'$'\n'"$END"

current="$(tr -d '\r' < "$root" | awk -v s="$START" -v e="$END" '$0==s{on=1} on{print} $0==e{on=0}')"
folders=$(( ${#labels[@]} ))

if [ -z "$current" ]; then
  echo "map: no map markers in $ROOT_FILE (add $START and $END where the map should go)"
  exit 1
fi
if [ "$current" = "$block" ]; then
  echo "map: up to date ($folders entries)"
  [ -n "$missing" ] && echo "map: without description:$missing"
  exit 0
fi
if [ "$check" -eq 1 ]; then
  echo "map: outdated (run update-map.sh or /context-keeper:map)"
  exit 1
fi

# Rewrite only the marked section, keeping the file's line endings.
crlf=0; grep -q $'\r' "$root" && crlf=1
tmp_new="$(tr -d '\r' < "$root" | MAPBLOCK="$block" awk -v s="$START" -v e="$END" '
  $0==s {print ENVIRON["MAPBLOCK"]; skip=1; next}
  skip && $0==e {skip=0; next}
  !skip {print}')"
if [ "$crlf" -eq 1 ]; then
  printf '%s\n' "$tmp_new" | sed 's/$/\r/' > "$root"
else
  printf '%s\n' "$tmp_new" > "$root"
fi
echo "map: updated ($folders entries)"
[ -n "$missing" ] && echo "map: without description:$missing"
exit 0
