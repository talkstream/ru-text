# Installing ru-text by hand

**Languages:** [Русский](INSTALL.md) | English

You usually do not need this file. The [README](README.en.md) carries one sentence you can
hand to an AI agent, and it installs the skill itself. Come here in three cases: no agent at
hand, the agent got it wrong, or the platform installs through its own tool rather than a
file copy.

Every path below comes from the tool makers' documentation. Continue.dev has no skills page, so its paths come from an issue in the project's repository. The same paths are recorded machine-readably in
[`tools/install-paths.tsv`](tools/install-paths.tsv), with the source URL and the date it was
last read. To check that a skill actually landed where it should:
`tools/probe-install.sh check <sandbox> <platform>`.

## The shared directory

Six platforms converged on one location: **`~/.agents/skills/`** for a user-level install and
**`.agents/skills/`** inside a project.

| Platform | Reads `~/.agents/skills/` | Reads `.agents/skills/` |
|---|---|---|
| Codex CLI | yes | yes |
| Cursor | yes | yes |
| Windsurf (now Devin Desktop) | yes | yes |
| GitHub Copilot | yes | yes |
| JetBrains Junie (Junie CLI) | yes | yes, in a trusted project |
| Google Antigravity | yes | yes |

So one install covers most of the field:

```bash
git clone https://github.com/talkstream/ru-text.git
mkdir -p ~/.agents/skills
cp -r ru-text/skills/ru-text ~/.agents/skills/ru-text
```

A skill copied into `~/.agents/skills/` is read by three Codex surfaces: the CLI itself, the ChatGPT desktop app in Codex mode, and the IDE extension. Plugins are not available in the IDE extension but standalone skills are, so copying reaches further than installing as a plugin.

Windows (PowerShell):

```powershell
git clone https://github.com/talkstream/ru-text.git
New-Item -ItemType Directory -Force "$env:USERPROFILE\.agents\skills" | Out-Null
Copy-Item -Recurse ru-text\skills\ru-text "$env:USERPROFILE\.agents\skills\ru-text"
```

## One command

Two public installers take the skill straight from this repository, with no cloning. Both read
the `main` branch by default, so what they install is current.

**skills** — the Vercel Labs catalogue. Installs all three skills at once:

```bash
npx skills add talkstream/ru-text
```

`skills` can pin a version: `npx skills add talkstream/ru-text#v3.0.0 -y` installs exactly that release.

Without flags it asks which skills to install and into which agents; `-y --all` answers for
you, and `-g` installs at user level instead of into the project. By default they land in
`.agents/skills/` inside the project, with links from `.claude/skills/`.

**skillsbd** — the NeuralDeep catalogue. Installs one named skill:

```bash
npx skillsbd add talkstream/ru-text/ru-text
```

It goes to `.agents/skills/ru-text/` inside the project. The corpus references come across in full either way.

Verified 25.12.2026 by a run with empty settings: `npx skills add talkstream/ru-text -y` and the `skillsbd`
command exited 0, and `skills` reported «Installed 3 skills». Without an interactive terminal (in a script, for example) `skills` needs `-y`: without
it the command exits with code 1 and installs nothing.

## Exceptions

These platforms either do not read the shared directory, or read more than it.

| Platform | Directory | Scope |
|---|---|---|
| Google Antigravity | `~/.gemini/config/skills/` | user; read by Antigravity, Antigravity IDE and Antigravity CLI |
| Windsurf (now Devin Desktop) | `~/.config/devin/skills/` | user, native directory |
| Windsurf (now Devin Desktop) | `.devin/skills/` | project; the former `.windsurf/skills/` is still read |
| Cursor | `~/.cursor/skills/` | user |
| Cursor | `.cursor/skills/` | project |
| Cursor | `~/.claude/skills/`, `~/.codex/skills/`, `.claude/skills/`, `.codex/skills/` | for compatibility with Claude Code and Codex |
| GitHub Copilot | `~/.copilot/skills/` | user |
| GitHub Copilot | `.github/skills/`, `.claude/skills/` | project |
| JetBrains Junie | `~/.junie/skills/`, `.junie/skills/` | user and project, native directory |
| Continue.dev | `.continue/skills/`, `.claude/skills/` | project |
| Cline | `~/.cline/skills/` | user |
| Cline | `.cline/skills/`, `.clinerules/skills/`, `.claude/skills/` | project |

Since 30 November 2026 Cursor is called Grok Build. The app and the terminal program both read the shared directory `~/.agents/skills/`; only the app reads the former `~/.cursor/skills/` and `.cursor/skills/`, so install into the shared one.

Junie CLI reads the shared directory `.agents/skills/` only in a trusted project. The documentation does not say whether the Junie plugin in the IDE reads it.

## Platforms with their own installer

Copying files here is pointless: the platform has its own mechanism.

### Claude Code

Inside a Claude Code session, one command at a time:

```
/plugin marketplace add talkstream/ru-text
/plugin install ru-text@ru-text
```

The marketplace is this very repository, so it always holds the latest version. Your copy does not update by
itself until you turn auto-update on: `/plugin` → **Marketplaces** → ru-text → turn auto-update on. The manual commands are under
[Updating](#updating).

**Installed it earlier as `ru-text@claude-community`?** That catalogue still serves 2.0.1, and Anthropic has
declared it deprecated: "It will be archived and then deleted"
([its README](https://github.com/anthropics/claude-plugins-community)). Three commands move you over:

```bash
claude plugin uninstall ru-text@claude-community
claude plugin marketplace add talkstream/ru-text
claude plugin install ru-text@ru-text
```

We ran both the install and the move on 24 December 2026 with Claude Code 2.1.358.

In a terminal the same commands read `claude plugin marketplace add talkstream/ru-text`, then
`claude plugin install ru-text@ru-text`. In the Claude Desktop app, plugins install through the
interface: the **+** button next to the prompt box → **Add plugins**; if there is no such item, **Plugins** →
**Browse plugins**. Add the `talkstream/ru-text` marketplace with the terminal command first: the app reads the
same settings. One install serves the CLI, the app (local
and SSH sessions), VS Code and JetBrains.

**Pin a version.** Add the release number to the address, and no newer versions will arrive:

```bash
claude plugin marketplace add talkstream/ru-text#v3.0.0
claude plugin install ru-text@ru-text
```

**Share with your team.** Run these in the project folder and commit `.claude/settings.json` to git:

```bash
claude plugin marketplace add talkstream/ru-text --scope project
claude plugin install ru-text@ru-text --scope project
```

The plugin is enabled for everyone, but each person has to download it: your colleagues run the second command
once on their own machine.

**Model.** In Claude Code the full check `/ru-text:ru-check` runs on the latest Sonnet
at `effort` level `medium`: the command's `SKILL.md` says so (the `model` and
`effort` fields), so there is no model to pick by hand. If Sonnet is not available to you,
switch to the latest Opus: `/model opus`.

### Codex and ChatGPT

They share plugins: "Plugins are available in ChatGPT on the web, desktop, and mobile, and in Codex in the
ChatGPT desktop app. Codex CLI also has a plugin browser"
([learn.chatgpt.com/docs/plugins](https://learn.chatgpt.com/docs/plugins)). On ChatGPT web and
in the ChatGPT desktop app, plugins install from the interface, on the **Plugins** tab. The shortcut is the
[ru-text card in the ChatGPT directory](https://chatgpt.com/plugins/plugins_6a6b66a0142c81918659256b4a12adba):
open it and press the plus button. What follows is about Codex CLI.

Add the marketplace first, then install. Both commands are non-interactive:

```bash
codex plugin marketplace add talkstream/ru-text
codex plugin add ru-text@ru-text
```

ru-text is also in the community catalogue `hashgraph-online/awesome-codex-plugins`, but on 25 December 2026 it
served version 2.10.10. The marketplace from this repository gives the latest one.

To pin a version, add `--ref`:

```bash
codex plugin marketplace add talkstream/ru-text --ref v3.0.0
codex plugin add ru-text@ru-text
```

The plugin browser works too: `/plugins` in a session, find ru-text, install. Either way,
**start a new session**: a plugin's bundled skills are loaded at session start.

**In Codex CLI call the skill by name.** Installed as a plugin: `$ru-text:ru-text вычитай этот текст`, the full
check is `$ru-text:ru-check`. Copied into `~/.agents/skills`: `$ru-text`. Since 0.176.0 Codex CLI shows the
model only the names and locations of skills, without descriptions
([documentation](https://learn.chatgpt.com/docs/build-skills)), so the word «вычитай» alone may not select
it. ChatGPT does not need this.

### Google Antigravity and Gemini CLI

```bash
agy plugin install https://github.com/talkstream/ru-text
```

Antigravity CLI installs the plugin straight from the repository, all three skills at once; running the same
command again updates the installed copy. Checked on 24 December 2026 with version 1.5.31.

Since 18 June 2026 Gemini CLI no longer serves personal accounts: free, AI Pro and Ultra
([Google's announcement](https://developers.googleblog.com/en/an-important-update-transitioning-gemini-cli-to-antigravity-cli/)).
If yours works under a company licence or a paid API key, the command is unchanged:

```bash
gemini extensions install https://github.com/talkstream/ru-text
```

The command asks two questions: whether you trust the folder and whether you agree to the install. Where there is
nobody to answer, add `--consent`.

### OpenClaw

```bash
openclaw skills install @talkstream/ru-text
```

Owner-qualified, not a bare slug: bare slugs are accepted only for already-installed or
unambiguous skills. Published on [ClawHub](https://clawhub.ai/talkstream/ru-text).

### Notion

Two paths; details in [notion/README.md](notion/README.md).

**The skill for Notion Agent.** Notion AI is part of the Business and Enterprise plans; on Free and Plus Notion
gives a small number of trial responses. Copy
[the template page](notion/ru-text-notion-skill.md) into Notion, open the page menu (three
dots) → **Use with AI** → **Use as AI skill**. Then select text and pick «ru-text» from the
menu, or type `/` in a Notion Agent chat and pick the skill.

**Notion via MCP** works with Claude Code and does not depend on the plan: install ru-text in
Claude Code, connect the [Notion MCP server](https://developers.notion.com/guides/mcp/get-started-with-mcp),
and ask Claude Code to read and edit pages.

### claude.ai, the Claude app and the Claude API

**claude.ai and the app: the whole plugin, no archive.** Open the
[plugins page](https://claude.ai/customize/plugins) → **Add** → **Add marketplace** → enter
`talkstream/ru-text`, then add ru-text from the list. The plugin works in chat on the web, in the desktop app
and on the phone ([documentation](https://claude.com/docs/plugins/overview)). On Team and Enterprise plans the
owner decides whether members may add marketplaces of their own.

**One skill as an archive.** The archive is already built: `ru-text-skill.zip` from the [latest
release](https://github.com/talkstream/ru-text/releases/latest). On the same plugins page: **Add** → **Upload plugin**; if your sidebar still shows **Customize**: **Customize** → **Skills** → **+** → **Create skill** →
**Upload a skill**. Skills are available on every plan, Free included, but code execution has to be enabled
([help article](https://support.claude.com/en/articles/12512180-use-skills-in-claude)). The archive holds a
single top-level folder, `ru-text/` — the shape both claude.ai and the API require — and 305 KB unpacked
against a 30 MB ceiling.

**The Claude API.** The same archive goes to `POST /v1/skills` with the `skills-2025-10-02`
beta header; the skill then joins a request through `container.skills` alongside the code
execution tool, which needs a second header of its own, `code-execution-2025-08-25`
([documentation](https://platform.claude.com/docs/en/build-with-claude/skills-guide)). The store is private to your workspace — there is no public catalogue.

⚠ We checked both claude.ai routes and the archive shape against the documentation, but have not yet installed
there or uploaded to the API ourselves.

⚠ Only the main `ru-text` skill goes there as an archive: frontmatter there accepts exactly six fields, and
`ru-check` and `ru-score` carry others. If you need them too, install the whole plugin: in chat, skills are picked with `/`.

### Managed Agents

An agent with a mounted repository reads skills only from a root `.claude/skills/`, which is
why this repository ships a link at `.claude/skills/ru-text` pointing at `skills/ru-text`.
One corpus, no copy.

The other route is the same archive through the Skills API, then a reference to the skill in
the agent's configuration ([documentation](https://platform.claude.com/docs/en/managed-agents/skills)).

⚠ We have not run this channel live: the link resolves in a clone, but how Anthropic's
repository mount treats it is something we did not measure.

### NeuralDeep

A Russian-language skills catalogue:

```bash
npx skillsbd add talkstream/ru-text/ru-text
```

The command writes the skill to `<cwd>/.agents/skills/ru-text`, the shared directory from the table above, so
there is nothing to move. The NeuralDeep
catalogue pins no version and always installs the current state of `main`.

## The ru-text server: if you want it

The skills work without a network. A server can be connected beside them: a program without a neural network that sets typography, points at bureaucratic wording and looks borrowed words up in the dictionaries. There is nothing to put on your computer. The address of the server, the buttons and the commands for each program are on the page [Connect the ru-text server](https://ru-text.org/en/connect/).

## What an agent cannot work out for itself

Four facts trial and error cannot discover, because they are negative.

**ru-text is not in the Cursor marketplace.** `/add-plugin` exists and works, but the search
finds nothing: we walked the whole catalogue and ru-text is not in it. Install by copying.

**Claude Code cloud sessions do not inherit the plugin.** A user-scope install does not carry over, and a cloud
session on Anthropic's servers does not add the marketplaces listed in the repository's `.claude/settings.json`.
Add ru-text to your [claude.ai account](https://claude.ai/customize/plugins) and start a new cloud session.
WSL sessions of the Claude Desktop app have no plugins at all.

**Anthropic's community catalogue trails and is closing.** `ru-text@claude-community` serves 2.0.1 and will
not be updated. `claude plugin list` shows what you have; the move is described under
[Claude Code](#claude-code).

**`npx skills add talkstream/ru-text` installs three skills**, not one: `ru-text`, `ru-check`
and `ru-score`. In Claude Code the latter two are slash commands; elsewhere they are
standalone skills. Without `-y` the command opens an interactive picker in an ordinary
terminal, so in a script it installs nothing. The install is project-scoped; add `-g` for a
user-level one. It populates `.windsurf/skills`, `.junie/skills` and `.continue/skills` only
when those directories already exist — it never creates them.

## Check the install

Start a new session and ask (in Russian, as the skill checks Russian text):

```
Вычитай с навыком ru-text фразу „Разговор займёт 10-15 минут“ и назови номер правила
```

The right answer: «Разговор займёт 10–15 минут», rule R21, a range of numbers. The rule number comes from the ru-text
references, so it cannot appear without the skill. No number, or a different one, means the skill did not load:
check which directory it went to.

## Updating

A one-shot install has no update mechanism: the agent installed the skill and forgot about
it. Come back every few months.

Three of the newer channels update differently, and it is worth knowing in advance. On
claude.ai a plugin from a marketplace is updated with **Check for updates**, or by itself if you turn on
**Sync automatically**; a skill uploaded as an archive is updated by uploading the archive again. On the Claude API it is a
new version through the same Skills API — and a version there is a complete snapshot, not a
delta. For Managed Agents with a mounted repository the update happens on its own, but only
when a session starts: commits pushed mid-session are not picked up by that session.


A copy install — **re-running the same command does NOT overwrite the directory.** `cp -r`
places the new version inside the old one, the previous release stays on top, and the agent
reads the file on top, so it goes on working from the older corpus. Verified by command:
after a repeat, `ru-text/ru-text/SKILL.md` appears.

Update by replacing the contents instead. This command leaves no nested copies and does not
depend on what was in the directory before:

```bash
git -C ru-text pull
rsync -a --delete ru-text/skills/ru-text/ ~/.agents/skills/ru-text/
```

The first command updates the copy you downloaded; without it rsync puts the old version back. The trailing slashes on both paths are required. Substitute your own destination — the one you
installed to. The replacement also removes any edits you made. No `rsync`? Delete the
destination directory by hand and copy again; what matters is that the old directory is gone.

After updating, make sure the skill is installed **exactly once**: a copy in a neighbouring
directory stays alive and feeds the agent the older corpus.

```bash
find ~ -name SKILL.md -path '*ru-text*' -not -path '*/node_modules/*' 2>/dev/null
```

```bash
npx skills add talkstream/ru-text -y        # skills CLI, project scope; installs three skills
npx skills add talkstream/ru-text -y -g     # the same, user scope
codex plugin marketplace upgrade            # Codex CLI
agy plugin install https://github.com/talkstream/ru-text  # Google Antigravity
gemini extensions update ru-text            # Gemini CLI
openclaw skills update @talkstream/ru-text  # OpenClaw
claude plugin marketplace update ru-text    # Claude Code, marketplace
claude plugin update ru-text@ru-text       # Claude Code, plugin; then restart Claude Code
```

The update goes to the same scope as the install: if you installed with `-g`, update with `-g`
too, or a project-scoped run reports success while the user-level copy stays old.

The current version and the list of changes are in the [CHANGELOG](CHANGELOG.md).
