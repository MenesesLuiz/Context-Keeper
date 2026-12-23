# Context Keeper

Leia em português: [README.pt-BR.md](README.pt-BR.md)

> A Claude Code plugin that builds a local second brain **made for AI** on your machine, and keeps it fed on its own.

## What it is

Context Keeper is a plugin with a skill. It interviews you, proposes a plan, and after you approve it, builds a folder of plain Markdown notes on your computer: your areas, projects, decisions and preferences. The AI loads this folder at the start of every session, reloads it after every compaction and records what was decided without you having to ask.

## The problem

The AI forgets. After many messages the context is compacted and details disappear. In a new conversation you explain everything again.

Many people try to fix this with Obsidian or Notion. Those tools were made for people to browse. On its own, the AI does not know the vault exists, what to read first or when to write. Context Keeper adds the rules and the automation that make a folder of notes useful to the AI. Obsidian is optional: the recommended default is a plain folder, and you can open it in Obsidian at any time.

## How it works

```
      every session              when a subject comes up          only when needed
 +------------------------+    +-------------------------+    +-----------------------+
 | HOT  (~2-3k tokens)    | -> | WARM                    | -> | COLD                  |
 | CLAUDE.md  rules + map |    | Projects/X/Index.md     |    | Decisions/, Research/ |
 | (neutral)              |    | "Current state"         |    | Journal/, NOW.md      |
 +------------------------+    +-------------------------+    +-----------------------+
            ^                                                              |
            +--------------- checkpoint: the AI updates the notes <--------+
```

- **A neutral map.** The root `CLAUDE.md` holds the rules and a map of every folder, one line each. It favors no subject. The AI reads one file and goes straight to the right project instead of searching your disk. The map is rebuilt from your real folders, including folders you create by hand.
- **Three layers.** Hot: `CLAUDE.md`, loaded every session (about 2-3k tokens; it grows with the map). Warm: a subject's index note, read when the subject comes up. Cold: decisions, research and journal, read only when needed.
- **Feeding rules.** The AI records decisions, project state, discoveries and your preferences, with absolute dates and without duplicating notes.

The hooks (Claude Code):

| Hook | What it does |
|---|---|
| Session start | Updates the map and shows it when it changed. Right after a compaction, reloads the now file and the latest journal entry. |
| Checkpoint | When the context has grown by 50,000 tokens since the last checkpoint, asks the AI to save to the brain before compaction summarizes the conversation. |
| Per message | When a message clearly names a folder of the map, adds that folder's "Current state" once per session. Subjects you do not mention are never loaded. |
| Environment memory (optional) | One note per computer with its system, hostname, hardware model, brain path, plugins and skills. The AI notices what is missing on your other computer and offers to install it. Off by default; the skill offers it if you use more than one computer. |
| GitHub sync (optional) | Pulls at session start and pushes after each checkpoint, to a private repository. |
| Local commits | With git turned on for the brain, commits locally after each checkpoint, without network. |

| Level | What it does | Tools |
|---|---|---|
| 1 Manual | Structure and rules. The AI uses the brain when you ask. | Any, including claude.ai on the web (a static copy uploaded to a Project) |
| 2 Connected | The AI loads the brain on its own and follows the feeding rules. | Claude Code, Codex, Gemini CLI, Cursor, Claude Desktop (guide not yet tested end to end) |
| 3 Automatic | Level 2, plus the hooks above. | Claude Code |

## Why not the native memory?

Context Keeper does not replace any feature of your AI tool. It adds:

- **A structure for a whole life,** across all your areas and projects, with decisions, journal and profile, in folders you own.
- **A map kept true and neutral,** rebuilt from the real folders, so the AI finds any subject without favoring one.
- **A checkpoint before compaction,** so decisions are written down before the conversation is summarized.
- **Setup by interview,** with a plan you approve before anything is created.
- **Sync between machines** through your own private GitHub repository.
- **Plain Markdown** that other AIs can use too (Codex, Gemini CLI and Cursor through their instruction files).

## Install

In a Claude Code session:

```
/plugin marketplace add MenesesLuiz/Context-Keeper
/plugin install context-keeper@context-keeper
```

Then ask for it: *"I want to set up a second brain so you stop forgetting things."* The hooks stay inactive until the brain exists.

### Requirements

- **Git.** The hooks and scripts run with `bash`. macOS and Linux already have bash; install git if `git --version` fails. On Windows, install [Git for Windows](https://git-scm.com/download/win), which brings Git Bash.
- **Claude Code**, installed with the official installer. On Windows, the executable bundled inside the Claude desktop app lives in a virtualized folder and does not work as a regular terminal command.

### Updating

Claude Code does not update plugins from third-party marketplaces on its own, so turn on auto-update once:

- **Recommended:** let the skill do it. During setup it offers to add `"autoUpdate": true` to the `context-keeper` marketplace in `~/.claude/settings.json`, with a backup.
- **By hand:** in `/plugin` > **Marketplaces**, select `context-keeper` and choose **Enable auto-update**. The switch next to the plugin in the plugin list only turns the plugin on or off.

With auto-update on, new versions arrive a few minutes after the first message of a session and load in the next session. To update right away, run `claude plugin marketplace update context-keeper` and start a new session. If the version still does not change:

```bash
git -C ~/.claude/plugins/marketplaces/context-keeper pull
```

### Other ways to install

- **Standalone skill (Claude Code):** copy `skills/context-keeper/` into `~/.claude/skills/`. Level 3 then requires the skill to edit your `~/.claude/settings.json` (with a backup).
- **Claude Desktop / claude.ai:** zip `skills/context-keeper/` and upload it under *Settings → Capabilities → Skills*. These apps have no hooks. Claude Desktop reaches level 2 through its Filesystem extension (the guide is not yet tested end to end). claude.ai on the web cannot read local files, so it works at level 1, with a static copy of the main notes uploaded to a Project.

## Usage

- *"Save what we decided today to the brain."*
- *"What was I working on?"*
- *"Import my Obsidian vault into the brain."*
- *"Review my second brain."*

The skill works in English and Portuguese. Brains in Portuguese use Portuguese names (`AGORA.md`, `Diario/`, `Projetos/`); the root is `CLAUDE.md` in every language.

```
SecondBrain/
├── CLAUDE.md         rules, navigation and the map (neutral, loaded every session)
├── NOW.md            current focus and open items (read on demand)
├── Profile/          who you are and how you like the AI to work
├── Work/, University/, ...   one folder per area of your life, each with its Index.md
├── Projects/         one folder per project, with its files and its context
├── Journal/          one entry per relevant session
├── Inbox/, Templates/, Archive/
└── .context-keeper/  config and hook state
```

The skill recommends keeping each project, code included, in its own folder under `Projects/`, and shows the exact moves. You do the moving.

### Several computers (optional)

The skill's first question asks how to start: a brain only on this computer, a new brain kept in a **private** GitHub repository, or a brain you already keep on GitHub. With sync on, each session pulls what changed on the other computer, each checkpoint pushes, and `/context-keeper:sync` does both on demand. Nothing is pushed when a session closes, so **run `/context-keeper:sync` before switching computers**. Conflicts are never resolved without you: the AI shows both versions and you choose.

## Privacy and safety

- Everything is local files on your computer. The plugin sends nothing anywhere unless sync is on. Notes the AI reads go to the AI provider, like any file it reads.
- With sync, the notes go to a **private** GitHub repository. The skill warns if the repository is public. GitHub is still a third party.
- Environment memory is off by default. When on, each computer's note holds the system, hostname, hardware model and the brain path (which contains your system user name). With sync on, it goes to your private repository.
- Before every commit and push the plugin makes, changed files are checked for common secret patterns (passwords, API tokens, GitHub/AWS/OpenAI-style keys, private keys). A match blocks the commit. A commit you make by hand is pushed as is.
- The AI is told never to record secrets in the brain.
- The skill never moves, renames or deletes your files.
- It asks before touching anything outside the brain folder, and backs up any configuration file before changing it.
- Nothing is committed to a repository you already had unless you agree to it in the plan.

## Evidence

- **Skill evaluation (0.4.1):** 4 fictional personas, 32 assertions. With the skill: 100%. Without it: 56%, or 69% leaving out the 6 assertions about the skill's own conventions. The assertions come from an evaluation run outside this repository and are not published yet.
- **Earlier round (0.2.0):** 97% with the skill, 71% without.
- **Hook cost, measured on Git Bash (Windows):** the per-message hook takes 0.14 to 0.32 s. Session start takes about 1.6 s on a real brain of about 30 folders, about 2.4 s with environment memory on.
- **Automated tests:** 43 hook tests in [`tests/test-hooks.sh`](tests/test-hooks.sh). The test scenarios are in `tests/skill-evals.json`; fictional users come from `tests/make-personas.sh`.

## Commands

| Command | What it does |
|---|---|
| `/context-keeper:checkpoint` | Saves to the brain what was decided and done in this conversation |
| `/context-keeper:map` | Reads the brain's folders, updates the map and asks for descriptions of new ones |
| `/context-keeper:review` | Checks the brain's health and proposes a cleanup |
| `/context-keeper:sync` | Syncs with the private GitHub repository now (pull, then push) |

## Repository layout

```
.claude-plugin/              plugin.json and marketplace.json
skills/context-keeper/       SKILL.md, references/, assets/ (templates in en/ and pt-BR/), scripts/
hooks/hooks.json             plugin hooks (SessionStart, UserPromptSubmit, Stop)
commands/                    checkpoint, map, review, sync
tests/                       test-hooks.sh, skill-evals.json, make-personas.sh
```

## License

[MIT](LICENSE). See the [CHANGELOG.md](CHANGELOG.md) for what changed and the [ROADMAP.md](ROADMAP.md) for what comes next.
