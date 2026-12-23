# Changelog

All notable changes to this project are documented here. Dates use `YYYY-MM-DD`.

## [Unreleased]

### Added
- **Context per message.** A `UserPromptSubmit` hook, `scripts/prompt-context.sh`: when a message clearly names a folder of the map (whole word, accents and case ignored, a hyphen counts as a space, 4 or more letters, generic structure names ignored, at most 2 folders), it adds that folder's "Current state" (up to ~1,500 characters) and the path of its index note to the context, once per folder per session. It prints nothing when there is no clear match, so nothing is loaded for subjects the user did not mention. A folder named like a common word (e.g. "Health") can match an unrelated message; it is added at most once per session.
- **Environment memory (optional).** With `"environment": true` in `.context-keeper/config.json` (new, default `false`), `scripts/environment.sh` keeps one note per machine in `Ambiente/` (pt-BR) or `Environment/` (English) at each session start: machine name, a short hash of the system's ID (never the ID itself), system, hostname, model, brain path, plugins (name and version) and skills, between markers that leave the user's own text alone. It rewrites the note only when something changed. The machine is found by `machine=<name>` in `~/.context-keeper/config`, then by the hash; otherwise the AI compares the known machines and asks the user (the hostname is only a hint). When plugins or skills differ between machines, the AI gets one line per change and proposes installing, never installs. Setup offers it to people who use more than one computer and asks the machine's name; "Bring a brain from GitHub" asks it too.
- **Local commits without sync.** When the brain's `.context-keeper/config.json` has `"git": true` and sync is off, the Stop hook commits locally after each checkpoint through `sync.sh commit` (secrets check first, no network, nothing pushed, message `context-keeper: checkpoint <date> (<host>)`). With sync on it pushes, as before. The skill writes `"git": true` when it creates the brain's repository, when it brings a brain from GitHub, and, in adopt mode, only if the user agrees in the plan to automatic commits in their existing repository. The plan now has a Git line saying what happens.
- When the skill creates a git repository for the brain it also writes `.gitattributes` with `* text=auto eol=lf`, so Windows (`core.autocrlf`) and macOS/Linux machines do not see false differences. "Bring a brain from GitHub" and "Sync with GitHub" add it to a brain that lacks it, run `git add --renormalize .` and commit.

### Changed
- The pointer `~/.context-keeper/config` is created only when the scripts and hooks will run (Claude Code, or a shell). Someone who uses only Claude Desktop, Cursor, ChatGPT or similar no longer gets it, and the plan leaves it out.
- The secrets check before a commit or push covers every changed text file, not only notes, and ignores letter case (`API_KEY=` is caught too); `brain-lint.sh` does the same. `.context-keeper/state/` is never committed.
- `tests/skill-evals.json` matches the current skill (root `CLAUDE.md`, `AGORA.md`/`NOW.md`, starting question, auto-update with consent) and adds a case for bringing a brain from GitHub.

### Fixed
- `brain-lint.sh` no longer reports a wikilink with an escaped alias inside a table (`[[Folder/Note\|Name]]`) as broken.

## [0.4.1] — unreleased

### Added
- **Starting question.** Setup now opens with: create a new brain only on this computer, create one and keep it on GitHub, bring a brain that is already on GitHub, or use a brain or notes already on this computer.
- **Bring a brain from GitHub:** a short path for a second computer, without interview. The skill clones the repository with plain git (so the user signs in once), checks that it is a brain, and sets up only that machine.

### Changed
- The docs and the end-of-setup guide make clear that sync is optional and teach the habit of running `/context-keeper:sync` before switching computers. Nothing is pushed when a session closes: a `SessionEnd` hook was considered and left out (Claude Code gives it 1.5 seconds, and plugins cannot raise that).

## [0.4.0] — unreleased

### Added
- **Sync with GitHub (optional).** During setup the skill offers to keep the brain in a private GitHub repository, created with the GitHub CLI or on the web. `scripts/sync.sh` pulls at session start (offline is skipped quietly), pushes after each checkpoint, and runs on demand with `/context-keeper:sync`. It never waits for a password, never resolves a conflict on its own and blocks any push with a possible secret. Failures are logged and reported to the AI at the next session start.
- The start hook tells the AI which notes changed on another machine.
- `sync.sh visibility` warns when the GitHub repository is public.

### Changed
- The map's top line uses the brain's `name` from `config.json`, so every synced machine writes the same map even if the folder has another name.
- With sync on, the map lists a folder once it holds a file (git does not carry empty folders, and listing them would make each machine write a different map).
- The secrets pattern lives in `lib.sh` and is shared by `brain-lint.sh` and `sync.sh`; it also catches `github_pat_` tokens.

## [0.3.2] — unreleased

### Added
- During setup, the skill offers to turn on auto-update for this plugin's marketplace (adds `"autoUpdate": true` to the `context-keeper` entry in `~/.claude/settings.json`, with consent and a backup). Third-party marketplaces do not update on their own, so without it users never receive fixes.
- An "Updating" section in both READMEs: how auto-update works, how to force an update, and a fallback that refreshes the marketplace copy with `git pull`.

## [0.3.1] — unreleased

The changes in this section were first distributed as 0.3.0, an intermediate development build that reached the marketplace without a release; installs that have it get this version after `/plugin marketplace update context-keeper`.

### Added
- **The map**: the root `CLAUDE.md` holds a map of every folder, two levels deep (`Area/Project/`), one neutral line each. The AI finds any area or project by reading one file instead of searching the disk.
- `scripts/update-map.sh` rebuilds the map from the real folders, between markers, without touching the rest of `CLAUDE.md`. Descriptions come from each folder's index note (`descricao:` / `description:`); `--check` only reports.
- `/context-keeper:map` command (Mode 5): updates the map and asks for descriptions of new folders.
- `brain-lint.sh` reports a map that no longer matches the folders.

### Changed
- **`CLAUDE.md` is the root file in every language**, modeled as a neutral global scope: purpose, rules of conduct, navigation, map (current and planned), conventions, feeding protocol and decisions. `BRAIN.md`/`CEREBRO.md` are gone for new brains (still detected in existing ones).
- **Neutral session start**: the start hook updates the map and prints it only if it changed; it no longer loads the now file at every start. The now file is read on demand and reloaded only after a compaction.
- Top-level folders are the areas of the user's life (University, Work, Projects...), each with an index note.

- **Git is a documented prerequisite** (on Windows, Git for Windows brings the Git Bash that runs the hooks and scripts). One bash implementation is kept for every system.
- The Claude Desktop guide uses the current menu names (*Settings > Extensions > Filesystem > Allowed Directories*, *Settings > Instructions for Claude*) and explains how to keep the map without scripts.

### Fixed
- The map no longer shows a template placeholder as the description of `Templates/`.
- The map has built-in descriptions for the PARA folders `2-Areas/` and `3-Recursos/` (`Areas`, `Resources`).

### Removed
- The separate projects map (`Projects-Map.md` / `Mapa-de-Projetos.md`): the map in `CLAUDE.md` replaces it.

## [0.2.0] — 2026-09-25

First public release.

### Added
- **Claude Code plugin** with its own marketplace: install with `/plugin marketplace add MenesesLuiz/Context-Keeper` and `/plugin install context-keeper@context-keeper`.
- **Hooks shipped with the plugin**, inactive until a brain exists:
  - `SessionStart` loads the now file and the latest journal entry at session start and right after every compaction;
  - `Stop` asks for a checkpoint when the context has grown by 50,000 tokens since the last one (`CONTEXT_KEEPER_CHECKPOINT_TOKENS`), measured from the transcript's real token usage.
- **Commands** `/context-keeper:checkpoint` and `/context-keeper:review`.
- **Brain pointer** `~/.context-keeper/config`, so hooks and the checker find the brain without editing `settings.json`.
- **Templates in English and Portuguese** (`BRAIN.md`/`NOW.md`/`Journal/` and `CEREBRO.md`/`AGORA.md`/`Diario/`), including an about-me note and a projects map. Hook messages follow the brain's language.
- **Project organization advice:** the skill recommends keeping each complete project in its own folder under `Projects/`, with its context notes, and shows the exact moves. It never moves the user's files itself.
- **Root `CLAUDE.md`** that imports the brain's rules, so Claude Code loads them in any folder inside the brain.
- **Test personas** (`tests/make-personas.sh`): fictional users with simulated home folders, used to test the skill without touching real data.

### Changed
- The skill is now in English, with 4 modes (Setup, Checkpoint, Import, Review) and 6 references. The interview still runs in the user's language.
- Obsidian is optional. A plain folder is the recommended default, and regular Markdown links with relative paths replace `[[wikilinks]]` as the default link style.
- Detection only looks in the user's home folder and in paths the user mentions.
- An Obsidian vault is treated as material to import into a lean brain; adopting it in place is only offered for small, well-organized vaults.
- The interview goes straight to at most 4 questions per round; the automation level is chosen inside the plan.

### Fixed
- `brain-lint.sh` no longer writes temporary files outside the brain. Before, a missing temp folder made the broken-link check skip silently.
- `brain-lint.sh` ignores project code kept inside the brain (nested git repositories, `node_modules`, build folders) and checks secrets only in Markdown notes.

## [0.1.0] — 2026-09-25

Initial draft of the skill, in Portuguese, as a standalone skill folder.
