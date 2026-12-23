# Changelog

All notable changes to this project are documented here. Dates use `YYYY-MM-DD`.

## [1.0.0] — 2026-12-22

First stable release. Covers everything since 0.2.0, including the development builds 0.3.0 to 0.4.1 that reached the marketplace without a release.

### Added
- **Neutral root and map.** `CLAUDE.md` is the root file in every language: rules, navigation and a map of every folder, two levels deep, one neutral line each. `scripts/update-map.sh` rebuilds the map from the real folders at session start, between markers, using each folder's `descricao:` / `description:`. `/context-keeper:map` updates it on demand and asks for descriptions of new folders. `brain-lint.sh` reports a map that no longer matches the folders.
- **Sync with GitHub (optional).** `scripts/sync.sh` keeps the brain in a private repository, created with the GitHub CLI or on the web: pull at session start (offline is skipped quietly), push after each checkpoint, `/context-keeper:sync` on demand. It never waits for a password, never resolves a conflict on its own, blocks any push with a possible secret and warns when the repository is public. The start hook tells the AI which notes changed on another machine.
- **Starting question** in setup: a new brain only on this computer, a new brain kept on GitHub, a brain already on GitHub, or notes already on this computer. "Bring a brain from GitHub" clones it and sets up only that machine, without interview.
- **Context per message.** A `UserPromptSubmit` hook, `scripts/prompt-context.sh`: when a message clearly names a folder of the map (whole word, accents and case ignored, a hyphen counts as a space, 4 or more letters, generic structure names ignored, at most 2 folders), it adds that folder's "Current state" (up to ~1,500 characters) and the path of its index note, once per folder per session. It prints nothing otherwise. Only the first 16 KB of the hook input are read.
- **Environment memory (optional).** With `"environment": true` in `.context-keeper/config.json` (default `false`), `scripts/environment.sh` keeps one note per machine in `Ambiente/` or `Environment/`: machine name, a short hash of the system ID (never the ID itself), system, hostname, model, brain path, plugins and skills. The machine is found by `machine=` in `~/.context-keeper/config`, then by the hash; otherwise the AI asks. When plugins or skills differ between machines, the AI proposes installing, never installs.
- **Local commits without sync.** With `"git": true` and sync off, the Stop hook commits locally after each checkpoint (`sync.sh commit`, secrets check first, nothing pushed). The skill writes `"git": true` only when it creates the repository, brings a brain from GitHub, or the user agrees in the plan.
- Setup offers to turn on auto-update for this plugin's marketplace (with consent and a backup of `~/.claude/settings.json`). An "Updating" section in both READMEs.
- `.gitattributes` with `* text=auto eol=lf` when the skill creates or syncs a brain's repository, so Windows and macOS/Linux machines do not see false differences.
- `tests/test-hooks.sh`: 43 automated hook tests.

### Changed
- Session start is neutral: it updates the map and prints it only if it changed. The now file is read on demand and reloaded only after a compaction.
- `update-map.sh` is faster: from about 12-14 s to about 1.1 s on Git Bash; session start takes about 1.6 s.
- Top-level folders are the areas of the user's life, each with an index note. The map's top line uses the brain's `name` from `config.json`; with sync on, it lists a folder once it holds a file.
- Git is a documented prerequisite (Git for Windows brings Git Bash). One bash implementation serves every system; the PowerShell versions were removed.
- The secrets check covers every changed text file, ignores letter case and also catches `github_pat_` tokens and PEM private keys (`-----BEGIN ... PRIVATE KEY-----`). The pattern lives in `lib.sh`, shared by `brain-lint.sh` and `sync.sh`. `.context-keeper/state/` is never committed.
- The pointer `~/.context-keeper/config` is created only when the scripts and hooks will run (Claude Code, or a shell).
- Nothing is pushed when a session closes; the docs teach running `/context-keeper:sync` before switching computers.
- The Claude Desktop guide uses the current menu names and explains how to keep the map without scripts.
- `tests/skill-evals.json` matches the current skill.
- READMEs rewritten for first-time visitors.

### Removed
- `BRAIN.md` / `CEREBRO.md` for new brains (still detected in existing ones) and the separate projects map: the map in `CLAUDE.md` replaces both.

### Fixed
- The map no longer shows a template placeholder as a description, and has built-in descriptions for the PARA folders `2-Areas/` and `3-Recursos/`.
- `brain-lint.sh` no longer reports a wikilink with an escaped alias inside a table (`[[Folder/Note\|Name]]`) as broken.
- The first sync of a repository without commits, and the map being rewritten back and forth between synced machines.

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
