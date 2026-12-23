# Interview and plan

Goal: collect the minimum needed to propose a good plan. Each question says **why it exists**; if the answer is already known (from detection or from something the user said), skip it.

How to run it:
- At most 3–4 questions per round.
- Offer clickable options with one marked as recommended, plus a free-text answer.
- Explain technical terms in one sentence for non-technical users ("hook", "frontmatter", "JSON").
- Speak the user's language; the brain will be built in it.
- Do not spend a round confirming the answers: section 1 of the plan ("What I understood") is the summary, and the user corrects it when replying to the plan.

---

## Starting question (always first)

Asked before the interview, as in SKILL.md (Mode 1, step 1). It decides the path, and answer 2 already says the user wants GitHub, so the interview does not ask it again.

1. Create a new brain, only on this computer
2. Create a new brain and keep it on GitHub, to use it on more than one computer (with a backup)
3. Bring a brain that is already on GitHub (no interview: see *Bring a brain from GitHub* in SKILL.md)
4. Use a brain or notes I already have on this computer (adopt or import)

---

## Quick path (5 questions)

The default. Start with these questions directly — do not spend a round asking "quick or full?". Skip any question the user's first message already answered, and mention in one line that a fuller interview is available if they want to fine-tune. Everything not asked takes the defaults at the end of this file.

Rounds: ask questions 1–4 in the first round (fewer if some are already answered). Question 5 is not asked on its own: present the automation levels as a choice inside the plan.

1. **What do you use AI for the most?** (multiple choice: programming, studies, office work, content creation, research, personal life and organization)
2. **Which projects or subjects are active right now, and where do their files live?** (free text: "list 1 to 5, one line each, with the folder if there is one"). Pre-fill with the project folders found during detection so the user only confirms.
3. **Which AIs do you use?** (confirm what detection found: Claude Code, Claude Desktop/claude.ai, Cursor, Codex, Gemini CLI, ChatGPT, other)
4. **Where should the brain live, and how do you want to view it?** Suggest a concrete path and offer:
   - **A plain folder on your computer (recommended).** Explain that the AI reads and writes the files straight from disk and does not open Obsidian the way a person does. For the AI, Obsidian changes nothing.
   - **Obsidian.** Only for *you* to browse the notes, see the graph and search. It can be added later by opening the same folder as a vault.

   Warn if the path is inside OneDrive/Dropbox: syncing is good for backup, but two machines editing at once can conflict.
5. **How much can the AI do on its own?** Level 1 Manual, 2 Connected or 3 Automatic (see `architectures.md`). Recommend 3 for Claude Code users and 2 for everyone else. Asked inside the plan, not as a separate round.

---

## Full path

Use it only when the user asks for it, or when their answers show needs the defaults do not cover (sensitive data, several machines, many ongoing areas).

### A — About you
*Why:* becomes the profile note. It is the context every AI should have and never does.
- What should the AI call you?
- What do you do (job, course, field)?
- Technical level: non-technical / use tools / write code.
- Language of the brain and of the answers.

### B — What the brain is for
*Why:* defines the top-level areas and the structure.
- Main uses (as in the quick path).
- Active projects and subjects, with one line of status each.
- Ongoing areas with no end date (health, finances, career, a university subject)? *These point to the PARA structure.*
- How often do new subjects start? *Many new subjects make the Inbox and triage more important.*

### C — Tools
*Why:* defines the integrations.
- Which AIs, and which one is the main one?
- Notes in Obsidian, Notion, Google Docs, OneNote? Import anything? *Triggers Mode 3.*
- Plain folder or Obsidian? *Recommend the plain folder and explain why (`architectures.md` → "Plain folder or Obsidian"). If Obsidian, ask whether they prefer `[[wikilinks]]` or regular Markdown links; recommend regular links.*
- More than one computer? *Affects syncing and the absolute paths in the pointer. If yes, ask this computer's name (e.g. "Desktop", "Notebook") for `machine=` in the pointer, and offer environment memory: one note per computer with its plugins and skills, so the AI notices what is missing on the other one.*

### D — Location, privacy and backup
*Why:* avoids data loss and leaks.
- Where to save the folder?
- Sensitive information (health, finances, client data)? *If yes: stress the no-secrets rule, recommend not syncing to a public cloud and, with git, a private repository only.*
- Version with git (full history, undo)? *Recommend it for technical users.*

### E — AI autonomy
*Why:* becomes the feeding rules in the root file.
- Automation level (1/2/3).
- When the AI wants to record something, it should:
  - **ask first**;
  - **write and tell** in one line (recommended);
  - **write silently** and list everything only at the checkpoint.
- May the AI create new folders on its own, or propose them first? (recommended: propose)

### F — How you like to work with AI
*Why:* becomes the conduct rules and the preferences note — things the user is tired of repeating.
- Plan and ask for approval before acting, or act directly?
- Short or detailed answers?
- Anything the AI does that annoys you? Anything it should always do?

### G — Existing material
*Why:* a brain that starts with useful content is one the user keeps using.
- Notes, documents or repositories that should feed the brain from day one? Where?
- Important old AI conversations (ChatGPT/Claude exports)? *Can be triaged in Mode 3.*

---

## Defaults for the quick path

| Item | Default |
|---|---|
| Language | The conversation's |
| Structure | *By subject* up to ~3 areas; *PARA* when there are ongoing areas plus projects |
| Viewing | Plain folder |
| Links | Regular Markdown links with relative paths |
| Write autonomy | Write and tell |
| New folders | Propose first |
| Conduct | Plan and ask for approval on big tasks; do small ones directly |
| Git | Yes for technical users creating a new brain; no for the others. In adopt mode, always ask |
| Sync with GitHub | Decided by the starting question; recommended only for people who use more than one computer |
| Environment memory | On for people who use more than one computer (starting answer 2, or they said so); off otherwise |
| Location | `~/SecondBrain` (pt-BR: `~/SegundoCerebro`; Windows: under `%USERPROFILE%`) |

---

## Plan format

Present the plan in the conversation with this format, translated to the user's language. Be concrete: real paths, real folder and project names. The user must be able to approve knowing exactly what will happen.

```markdown
# Your Second Brain plan

## 1. What I understood
- **You:** <name, what you do, technical level>
- **Used for:** <uses>
- **Active subjects:** <list>
- **AIs:** <tools> (main: <X>)
- **Material to import:** <sources or "none">

## 2. Choose the structure
**Option A — By subject** (recommended: <reason in one line>)
<tree with the real names>

**Option B — PARA**
<tree with the real names>

**Viewing:** plain folder (recommended) or Obsidian — <choice and, if Obsidian, the link style>

## 3. Choose the automation level
| Level | What it does | What it touches on your computer |
|---|---|---|
| 1 Manual | ... | only the brain folder |
| 2 Connected | ... | <exact files> |
| 3 Automatic (recommended) | ... | <exact files> |

**Git:** <"a local commit after each checkpoint, nothing is sent" | with sync: "a commit after each checkpoint, also pushed to your private GitHub repository" | "no"> (adopting a folder that is already a git repository: ask whether it may receive these automatic local commits)

**Environment memory** (only for more than one computer): <"on: one note per computer in `Environment/`, with its plugins and skills, plus its system, hostname, hardware model and the brain path (which contains your user name); with sync on, it goes to your private repository. This computer is called <name>" | "off">

**Only if the starting answer was 2: how should the GitHub repository be created?** (the notes go to a **private** repository on GitHub, a third party)
- The skill creates it with the GitHub CLI (`gh`; needs it installed and signed in)
- I create an empty private repository on github.com and paste its address

## 4. What will be created in `<path>`
- <root file>, <now file>, Profile/..., <subjects>/Index.md, ...

## 5. What will change outside the brain
- `~/.context-keeper/config` — pointer to the brain, plus this computer's name if there is more than one (new file; only if the scripts and hooks will run, as in Claude Code; leave this line out for Claude Desktop, Cursor, ChatGPT and similar)
- `~/.claude/settings.json` — turns on auto-update for the context-keeper plugin, so fixes reach you (backup at `settings.json.bak-YYYY-MM-DD`; only if installed as a plugin)
- `<file>` — <what changes> (backup at `<file>.bak-YYYY-MM-DD`)

## 6. Your projects (recommendation — you move them, I don't)
- Recommended organization: each project in its own folder under `Projects/`, with its files and its context notes (see `architectures.md` → "Organizing projects").
- Suggested moves: `<current path>` → `<Brain>/Projects/<name>/...` (one line per project), plus any side effect to watch (paths in editors or scripts, cloud sync).
- Until you move them, the brain records where each project lives today.

## 7. Starting content
- <subjects that get an index note with Current state>
- <imports and how they will be triaged>

## 8. What you will need to do
- <manual steps, e.g. paste a rule into Cursor> (or "Nothing")

## 9. How to undo
- Delete `<path>` and `~/.context-keeper/` (if it was created), and restore the backups listed in item 5.

**Reply with your choices (e.g. "A + level 3") or ask for changes.**
```

After approval, save the final version to `<brain>/.context-keeper/setup-plan.md`.
