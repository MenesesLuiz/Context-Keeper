# Roadmap

Current version: **1.0.0** (released 2026-12-22)

## Decisions (2026-09-25)

- **Name:** `context-keeper`.
- **License:** MIT.
- **Distribution:** Claude Code plugin, with the marketplace in this same repository. The skill folder also works on its own.
- **Language:** English is the main language (skill, `README.md`, docs). `README.pt-BR.md` serves the Brazilian audience, and brains can be built in Portuguese with Portuguese names.
- **Obsidian:** optional. The recommended default is a plain Markdown folder, because the AI reads the files straight from disk.
- **Simplicity:** short, fixed steps. No emojis in the README or in anything the skill writes.

## Done

- [x] **Phase 1 — `context-keeper` plugin:** manifests, hooks inside the plugin, `~/.context-keeper/config` pointer, commands.
- [x] **Phase 2 — Optional Obsidian:** interview question, regular Markdown links by default, checker validates both link styles.
- [x] **Phase 3 — English and simplification:** skill in English, templates in `pt-BR/` and `en/`, hook messages in the brain's language, READMEs in English and Portuguese.
- [x] **Phase 4 — Real tests (2026-09-25):** 97% with the skill vs 71% without on the persona scenarios; adopt end to end; real Claude Code session; checkpoint trigger measured in context tokens (default 50,000).
- [x] 0.3: neutral `CLAUDE.md` root with an automatic map, `/context-keeper:map`, Git as prerequisite with one bash implementation, auto-update offered in setup.
- [x] 0.4: optional sync with a private GitHub repository, starting question and "bring a brain from GitHub".
- [x] 0.5: optional environment memory and per-message context (`UserPromptSubmit`).
- [x] 0.4.1 evaluation (2026-12-11): 100% with the skill vs 56% without, 4 personas, 32 assertions.
- [x] Local commits after checkpoints only with `"git": true`; secrets check on every changed text file; 43 automated hook tests.
- [x] **1.0.0 (2026-12-22):** faster map, READMEs for first-time visitors.

## Later

- MCP server for the brain (`search`, `read_state`, `record_decision`, `checkpoint`), so other MCP-capable AIs can use it with the same rules.
- Dedicated importers: ChatGPT export (`conversations.json`), Notion.
- A tested Claude Desktop guide.
- `brain-lint` warnings for old items piling up in the now file and for projects stalled for a long time.
- Submission to Anthropic's community marketplace, after some real users.

## Dropped

- PowerShell versions of the scripts: Git (with Git Bash on Windows) is a prerequisite, so one bash implementation serves every system.
- `SessionEnd` hook: Claude Code gives it 1.5 seconds, and running `/context-keeper:sync` before switching computers solves the need.
