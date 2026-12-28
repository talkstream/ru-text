# ru-text

[![Version](https://img.shields.io/github/v/release/talkstream/ru-text?label=version&color=2ea44f)](https://github.com/talkstream/ru-text/releases/latest) [![License](https://img.shields.io/github/license/talkstream/ru-text?label=license&color=blue)](LICENSE) [![GitHub stars](https://img.shields.io/github/stars/talkstream/ru-text?style=flat&label=stars)](https://github.com/talkstream/ru-text)

[Русский](README.md) · [Website](https://ru-text.org/en/) · [Install](INSTALL.en.md) · [What changed](CHANGELOG.md) · [Sources](skills/ru-text/references/sources.md)

## At a glance

- **What it is.** A Russian proofreading skill for AI agents. It checks typography, bureaucratic register and the tells of AI-written text, and shows the rule behind every edit.
- **Who it is for.** People who use an AI agent to write or edit Russian: authors, editors, UX writers and people who handle business correspondence.
- **Works in.** Claude Code, Codex and ChatGPT, Cursor, GitHub Copilot, Google Antigravity and others (full list under Install).
- **Licence and data.** MIT licence. The skill makes no network calls and collects no data.
- **Releases.** 39 releases since March 2026.
- **Stars.** 331 GitHub stars.
- **Catalogues.** The skill is in [VoltAgent/claude-code-skills](https://github.com/VoltAgent/claude-code-skills), a curated list of agent skills with more than 38,000 GitHub stars.

Figures in this block are as of 26 December 2026.

<details>
<summary>สรุปภาษาไทย · Summary in Thai</summary>

- ru-text คือทักษะ (skill) ตรวจแก้ภาษารัสเซียสำหรับเอเจนต์ปัญญาประดิษฐ์ (AI Agent)
- ตรวจสอบการจัดวางตัวอักษร สำนวนภาษาราชการ และข้อความที่เขียนโดย AI และแสดงกฎเบื้องหลังการแก้ไขทุกจุด
- สำหรับผู้ที่เขียนหรือตรวจแก้ภาษารัสเซียด้วยเอเจนต์ AI
- ใช้งานได้ใน Claude Code, Codex และ ChatGPT, Cursor, GitHub Copilot, Google Antigravity และอื่นๆ
- ซอฟต์แวร์โอเพนซอร์ส สัญญาอนุญาตแบบ MIT ตัวทักษะไม่เรียกใช้งานเครือข่ายและไม่เก็บข้อมูลใดๆ
- ออกแล้ว 39 รีลีสตั้งแต่เดือนมีนาคม 2569 และมี 331 ดาว (stars) บน GitHub ณ วันที่ 26 ธันวาคม 2569
- อยู่ใน VoltAgent/claude-code-skills ซึ่งเป็นรายชื่อทักษะเอเจนต์ที่คัดสรรโดยผู้อื่น

</details>

Your AI agent is already putting your thoughts into Russian, and it shows: straight quotes where the language wants guillemets, a hyphen where it wants an em dash, "в целях повышения эффективности" ("with a view to increasing the efficiency of"), "Отличный вопрос!" ("Great question!"). The thought is yours; the voice is a machine's.

ru-text is a Russian proofreading skill for AI agents. It works inside the agent and, when you ask, fixes typography and bureaucratic register, and finds seventeen tells of machine-written text. For every edit it gives you the fragment and the rule behind it.

The rules tell it to leave living speech alone: in a personal blog, on social media and in a chat with colleagues, «ну», «кстати» and «как-то» are not filler. Bureaucratese and stock phrases the skill does replace, and for every replacement it names the rule. And it will not rewrite your file until you ask it to.

## Install

Hand this sentence to your AI agent:

> Установи навык https://github.com/talkstream/ru-text глобально и вызывай его, когда работа идёт над качеством русского текста: вычитка, типографика, очистка от нейрослопа, редактура, UX-тексты, деловая переписка — или по прямому упоминанию ru-text.

*In English: install the ru-text skill globally and invoke it when the work is about the quality of Russian text — proofreading, typography, neuroslop cleanup, editing, UX copy, business correspondence — or when ru-text is named directly.* Hand your agent the Russian, not the translation.

That is usually enough: the agent knows where its platform keeps skills better than a year-old instruction does. It works in Claude Code, Codex, Cursor, GitHub Copilot, Google Antigravity, Windsurf, Continue.dev, Cline and JetBrains Junie. Gemini CLI and OpenClaw install the skill with their own command, given in [INSTALL.en.md](INSTALL.en.md#google-antigravity-and-gemini-cli).

If you would rather run a command, two installers do it: `npx skills add talkstream/ru-text` puts all three skills into the project, and `npx skillsbd add talkstream/ru-text/ru-text` installs one into a directory of its own. Details and flags are in [INSTALL.en.md](INSTALL.en.md#one-command).

In ChatGPT you do not need that sentence — there is a card in the plugin directory:

[![Install in ChatGPT and Codex](https://img.shields.io/badge/Install_in_ChatGPT_and_Codex-000000?style=for-the-badge)](https://chatgpt.com/plugins/plugins_6a6b66a0142c81918659256b4a12adba)

Open it and press the plus button. The skill then works in ChatGPT — in the browser, in the desktop app and on the phone. Codex runs it inside that same desktop app; in Codex CLI it is the sentence above that installs it.

The agent picks skills up when a session starts, so start a new one. Then try it on real text: give the agent a paragraph and ask it to "вычитай" ("proofread this"; in Codex CLI, with the [skill's name](INSTALL.en.md#codex-and-chatgpt)). What comes back is a corrected version and a list of edits. No list — the agent did not load the skill; see [INSTALL.en.md](INSTALL.en.md).

## The server: the same answer every time

A skill reads a text through a model, and two runs may differ. The ru-text server has no neural network: until the rules change, the same text gets the same edit. It sets quotes, dashes and no-break spaces, points at bureaucratic wording and looks borrowed words up in the normative dictionaries.

There is nothing to install: [connect it to your AI](https://ru-text.org/en/connect/). Signing in is one button, without a name or an e-mail. 50 checks a day are free. The skills work without it too.

To try it on the site, [check a paragraph](https://ru-text.org/en/check/).

## What a day with it looks like

Three short moves.

**You write, you ask for a proofread.** "Вычитай это письмо" ("proofread this email"). Back comes the corrected text and a list: what was replaced and under which rule. You need not accept all of it — the rule is named, so there is something to argue with.

**The agent writes, and the skill cleans when it is called.** In text the agent writes with the skill, it sets quotes and dashes by the skill's table from the start. If you gave it your own text to proofread, typography fixes stand in the list with all the others. If you asked for something else, say to shorten an email, and the agent fixed typography in your text along the way, the skill tells it to say so in the last line of its reply, in the language of the reply: «Типографика поправлена с ru-text» ("typography fixed with ru-text"). The skill forbids putting that line in the text itself, a file or a commit, and drops it when you asked for the text alone or for JSON. In a chat reply, `ru-check` writes ordinary spaces in the corrected text and marks the places of no-break spaces with "⍽" in the table of changes. In a file the agent writes with a tool, a no-break space is set by codepoint (details in `docs/invocation-3.0.md`).

> [!TIP]
> **Did you know?** The skill runs when you ask. For typography in all of the agent's Russian text, add one line to the agent's standing instructions: «Русский текст пиши с навыком ru-text» ("write Russian text with the ru-text skill"). In Claude Code that is the CLAUDE.md file, in the Claude app the project instructions or personal preferences.

**Before publishing, ask for a score.** "Оцени этот текст от 0 до 10" ("score this text from 0 to 10"): 0–10 across five dimensions, and every remark comes with a quotation. A model gives the score, and two runs may differ, so compare one text before and after editing.

Along with the score, the rubric prints what it did not measure: factual accuracy, fit with the audience, the author's voice, originality, effectiveness, conformity to the brief. The author's voice is not part of the score.

The two top labels, "Эталонный" ("Benchmark") and "Хороший" ("Good"), do not go to a document that stayed a chat transcript or was written for a search engine: such a text can be clean in every phrase and useless as a whole.

In Claude Code these moves have commands: `/ru-text:ru-check` for the analysis with a rule behind each finding, `/ru-text:ru-score` for the number. On the other platforms, words are enough; in Codex CLI you call the skill [by name](INSTALL.en.md#codex-and-chatgpt). In the full build the `/ru-text:ru-check` command runs on the latest Sonnet (the Claude directory build does not pin a model); if Sonnet is not available to you, switch to the latest Opus (`/model opus`) — details in [INSTALL.en.md](INSTALL.en.md#claude-code).

**Three requests to start with.**

- "Вычитай этот текст" ("proofread this text") — edits the text and returns a list of changes (`ru-text`);
- "Прогони ru-text по этому письму" ("run ru-text on this email") — a check against the whole corpus, no file edited (`ru-check`);
- "Оцени текст от 0 до 10" ("score this text from 0 to 10") — a score across five dimensions (`ru-score`).

## What it catches

Catching a model by its vocabulary is hopeless: the vocabulary is ours. Its manner gives it away. It compliments your question, and argues with something nobody said.

Here are five sentences with not one fact in them:

> Отличный вопрос! Сейчас всё объясню — коротко, без воды и по делу. Скажу честно: тут есть нюанс. Давайте разберёмся, как это работает. Дело не в скорости, а в предсказуемости.

*"Great question! I will explain it all now — briefly, no fluff, straight to the point. I will be honest with you: there is a nuance here. Let us work out how this works. It is not about speed, it is about predictability."*

The same answer from someone who has something to say:

> Под нагрузкой система замедляется предсказуемо: очередь растёт линейно до 800 запросов в секунду, дальше отказы. Вот замеры.

*"Under load the system slows down predictably: the queue grows linearly up to 800 requests per second, and past that it starts failing. Here are the measurements."*

The devices, in order:

- "Отличный вопрос!" ("Great question!") — assistant-register filler;
- "коротко, без воды и по делу" ("briefly, no fluff, straight to the point") — praising yourself for brevity;
- "скажу честно" ("I will be honest") — declared sincerity;
- "давайте разберёмся" ("let us work this out") — a hollow opener;
- "дело не в скорости, а в предсказуемости" ("it is not about speed, it is about predictability") — manufactured antithesis: it denies what nobody asserted.

I see the first version every day — in other people's READMEs and in my own drafts. It reads smoothly and reports nothing.

Before it raises a finding, the skill reads the carve-outs. Inside a quotation, in an analysis of someone else's text, in a legal formula, the device is legitimate. And the tricolon, the model's favourite rhythm of three, is legitimate when there really are three things.

There are seventeen such tells in all. Two of them are charged against the document as a whole, because no local edit repairs them: a text that stayed a transcript of a chat with a neural network, and a text written for a search query.

The skill takes bureaucratic register apart the same way: "ответственными лицами осуществляется контроль за надлежащим исполнением поручений" ("monitoring of the proper execution of instructions is carried out by the responsible persons") becomes "ответственные лица контролируют исполнение поручений" ("the responsible persons monitor the execution of instructions"). In the corpus "осуществлять контроль" is simply "контролировать" ("to monitor"), "надлежащий" ("proper") is in the stop-word catalogue and is dropped here without loss of meaning, and the passive gives way to the active voice, because the agent is already named in the sentence. The edit adds no new facts.

Beyond prose it knows interfaces and correspondence: a button names the action, "Отмена" ("Cancel") rather than "Нет" ("No"); an error says what happened and what to do next; a subject line leads with the business at hand; "довожу до сведения" ("I hereby bring to your attention") unfolds into "сообщаю" ("I am letting you know").

On a landing page and in documentation, "команда профессионалов" ("a team of professionals") gives way to something a reader can check, the conclusion moves to the top, and a link says where it leads.

## What you decide

**Your request outranks the rules.** Say "пиши разговорно" ("write it conversationally") and it will be conversational. The same goes for an academic, legal, literary or SEO style. The rules are defaults, and a direct request from you cancels them.

**You decide when the skill is called.** The install sentence asks the agent to invoke the skill when the work is about the quality of Russian text, or when you name ru-text directly. Want it less often: add to the agent's standing instructions "вызывай ru-text, только когда я прошу вычитку" ("invoke ru-text only when I ask for a proofread"). Want it always: "Русский текст пиши с навыком ru-text" ("write Russian text with the ru-text skill"). The agent follows your wording.

**Your file does not change unasked.** When it checks, the skill hands back the corrected version and a list of the changes; it edits your file only if you asked for that directly.

**Someone else's text stays theirs.** Quotations, code and third-party fragments inside your document are reproduced as they are: a remark about them, perhaps; an edit to them, never.

**It switches off where it was installed.** In Claude Code the plugin is disabled or removed in the `/plugin` list; in ChatGPT, claude.ai and Notion, where it was added; in Gemini CLI and OpenClaw, with the tool that installed it. If you installed it with the phrase, delete its `ru-text` folder.

## What the plugin runs and sends

Nothing of its own. The skills contain no program code and no server, the plugin makes no network calls and sends nothing to the author: it is Markdown instructions for your AI agent. Your own agent processes the text; where it sends it is decided by its settings and its provider's terms, not by ru-text. The repository also holds shell scripts of checks for the author (`tools/`); the skills do not run them, and the Claude directory build does not include them.

What the skills do once you call them, in Claude Code and in the full build (the repository and its releases on GitHub):

- `ru-text` reads its references (`references/`) as needed; it declares no pre-approved tools, so reading follows your host's ordinary permissions.
- `ru-check` and `ru-score` read the references and search them: `allowed-tools: Read, Grep, Glob` pre-approves exactly those three tools (it forbids nothing). `disallowed-tools` (`Write`, `Edit`, `NotebookEdit`, `Bash`, `PowerShell`, `Monitor`) is what stops them from writing files and running commands; the list closes the named paths, not every possible one, as [docs/read-only-enforcement.md](docs/read-only-enforcement.md) says.
- Both run in a separate subagent (`context: fork`) and wait for its result (`background: false`).
- `ru-check` additionally sets `model: sonnet` and `effort: medium`.

These keys act only in the full build and only in Claude Code. In the Claude directory build each skill keeps just `name`, `description` and `allowed-tools`: your host's defaults apply there, which means `ru-check` is not pinned to Sonnet and there is no subagent, and the ban on writing and running commands is stated in the instruction text, not removed from the tools.

## What it costs you in context

ru-text does not run the whole corpus over every paragraph — that would be waste, and you would be the one paying for it.

When the skill is called, one file is in context (4 kilobytes): the typography table and the most frequent stop-words. The references sit beside it and load only when needed: "вычитай" ("proofread") adds the index of AI-text tells (10 kilobytes). Say "полная вычитка" or "прогони ru-text" ("full proofread", "run ru-text") and the skill reads 251 to 295 kilobytes of rules, depending on the text.

If your instructions ask the agent to check its own text (a line in CLAUDE.md, say), a fast pass runs: typography and stop-words — the things a single line decides. Five findings, or even one tell of AI-written text, and the pass turns into a full proofread: whether a device is legitimate is decided by the carve-outs, and those exist only in the full reference. And the fast pass never calls itself a full proofread.

## The corpus

Over 2,000 linguistic atoms: rules, wrong → right pairs, dictionary entries and carve-outs. That is a floor, not an exact number, and a command from the GitHub repository counts it (the Claude directory build has no `tools/`):

```bash
tools/extract-atoms.sh skills/ru-text | wc -l
```

I used to type that number in by hand. It drifted apart across nine files, and in the note recording the fix I got even the number of files wrong. Now a script prints it.

The corpus sits in 14 reference files, and they load on demand. Open any of them and count the rules yourself.

- [`typography.md`](skills/ru-text/references/typography.md) — quotes, dashes, non-breaking spaces, digit grouping, abbreviations
- [`info-style.md`](skills/ru-text/references/info-style.md) — the catalogue of 92 stop-words, text structure, facts instead of judgements
- [`editorial-punctuation.md`](skills/ru-text/references/editorial-punctuation.md) — complex sentences, comma traps, introductory words
- [`editorial-grammar.md`](skills/ru-text/references/editorial-grammar.md) — agreement, pleonasms, verb government, gerunds, homophones
- [`ux-writing.md`](skills/ru-text/references/ux-writing.md) — buttons, errors, empty states, forms, notifications, confirmation dialogs
- [`business-writing.md`](skills/ru-text/references/business-writing.md) — emails, messengers, tone, meeting notes
- [`anti-patterns.md`](skills/ru-text/references/anti-patterns.md) — wrong-to-right pairs, grouped by severity
- [`addenda.md`](skills/ru-text/references/addenda.md) — seventeen tells of machine writing, with their carve-outs and the uppercase rule
- [`scoring.md`](skills/ru-text/references/scoring.md) — the scoring rubric: dimensions, weights, lower bounds
- [`sources.md`](skills/ru-text/references/sources.md) — sources and attribution

## What's new in 3.1

- **The server.** Until the rules change, it edits the same text the same way, and it looks borrowed words up in the dictionaries. [How to connect it](https://ru-text.org/en/connect/).
- **A check on the site.** Paste a paragraph and see what the program finds: [ru-text.org/en/check](https://ru-text.org/en/check/).
- **The dash after a pronoun.** The rules now name the cases where it is right: «Ты — повар, я — официант».

## What's new in 3.0

- **The skill works when you ask.** Typography used to go into all of the agent's Russian text; now it comes when you call the skill. To have the agent always write by the rules, add one line to its instructions: «Русский текст пиши с навыком ru-text» ("write Russian text with the ru-text skill").
- **«Вычитай» ("proofread") is an edit and not the full check.** The word used to call the full check too; now you ask for that with «прогони ru-text» ("run ru-text").
- **The full check is told to open more.** The sections on grammar, punctuation and the tells of AI-written text for every text, the rules for interfaces and letters when the text is one. On 24 texts it listed 154 findings against 181 for 2.12.2, and three model judges marked a lost meaning 7 times against 21 (Claude Code 2.1.358, Sonnet 5.6, one answer per text, 26 December 2026).
- **An edit is forbidden to add facts.** It changes numbers, names, dates, quotations and the degree of certainty only where a rule requires it, and names the rule. Advice without a source it is told not to pass off as the author's own, but to ask who gave it.
- **The rule is named in words, not only by its number:** «дефис вместо тире, R15» ("a hyphen instead of a dash").
- **You choose the typography:** apply it in full, apply it without non-breaking spaces, or leave it alone.
- **The score moves in steps of 0.5.** "No issues" is a normal answer too.
- **A new logo and a new site:** [ru-text.org](https://ru-text.org).

## What's new in 2.12

- **The full check is not allowed to judge non-breaking spaces it cannot see.** An ordinary space and a non-breaking one look the same, and the model cannot know which of them stands in the text or in its own reply. So `ru-check` is told not to call such places errors, not to promise that it inserted the character, and to gather them under «Не проверено» ("not verified"), one line per rule. `ru-score` is told not to take points off for them.
- **Claude Code installs from this repository.** Anthropic's community catalogue is being closed and still serves 2.0.1; [INSTALL.en.md](INSTALL.en.md#claude-code) shows how to move.
- **Instructions for Codex CLI, Antigravity and claude.ai are updated:** in Codex CLI you call the skill by name, `$ru-text:ru-text`; Antigravity installs the plugin with one command; in claude.ai the plugin is added without an archive.

## What's new in 2.10

This release refreshes the README and gathers in one place the main points of versions 2.4–2.9.

- **In the full build the analysis in Claude Code runs on Sonnet.** The `SKILL.md` of `/ru-text:ru-check` sets `model: sonnet` and `effort: medium`, and tells it to read the references by a direct path; the search stays as the fallback. The Claude directory build does not carry these keys: your host's defaults apply there.
- **In general and web text a percent sign is written flush against the number:** `100%`, not `100 %`. An ordinary space allows a line break, and the sign can end up at the start of the next line. The rule sits in the skill's typography table. If your instructions or a template have `100 %`, that is a habit, not a request about style: in the text the agent writes `100%`.
- **An ellipsis inside a sentence takes no space before it and a space after it.** At the start and at the end of a sentence the ellipsis sits flush against the word. An omission in a quotation is set the same way as a pause. The contradiction between the two ellipsis rules is resolved.
- **Digit grouping and the decimal comma no longer quarrel.** `1,500,000` has two commas: they go, and spaces take their place. The rule forbids removing a single comma: it may be a decimal fraction.
- **The full stop after a unit of measurement stays when it ends the sentence:** "Вес 5 кг." ("Weight 5 kg.") does not run into the next sentence.
- **A non-breaking space follows all eight one-letter words:** в, к, с, о, у, и, а, я. Short retellings of the rule kept dropping "я"; now the repository's check compares them with the rule.
- **An entry in the pleonasm table is a finding, not an automatic fix.** The extra word may carry a contrast, and then deleting it changes the meaning.

The full list is in the [CHANGELOG](CHANGELOG.md).

## Updating

A one-shot install has no update mechanism: the agent installed the skill and forgot about it. There is one signal — the repository's releases: Watch → Custom → Releases. When a release notification arrives, ask your agent to update the skill. Re-running the copy command from the install is no use: it does not update but places the new version inside the old one. The commands for each platform are in [INSTALL.en.md](INSTALL.en.md#updating).

Anthropic's community catalogue still serves 2.0.1 and is being closed. If `claude plugins list` shows `ru-text@claude-community`, move to this repository's own marketplace: three commands in [INSTALL.en.md](INSTALL.en.md#claude-code).

## Sources and credits

These books, guides and tools taught me how to work with Russian text. If ru-text saves you time — buy these books and use these tools.

**Typography and layout.** Artyom Gorbunov, "Typography and Layout" · [Bureau Gorbunov's Tips](https://bureau.ru/soviet/) · A. Milchin and L. Cheltsova, "The Publisher's and Author's Handbook" · [Ilya Birman's typography layout](https://ilyabirman.ru/typography-layout/) · [Type.today journal](https://type.today)

**Information style.** Maxim Ilyakhov, "Write, Shorten" and "Clear and Understandable" · [T—Zh editorial policy](https://journal.tinkoff.ru/manual/) · [Kontur guides](https://guides.kontur.ru) · [Yandex Gravity UI](https://gravity-ui.com)

**Writing and language.** Artemy Lebedev, "[Mandership](https://www.artlebedev.ru/kovodstvo/)" · Nora Gal, "[Living Word and Dead Word](http://lib.ru/TRANSLATORS/NORA_GAL/slowo.txt)" · D. Rozental's reference books · M. Ilyakhov and L. Sarycheva, "New Rules of Business Correspondence" · [Ozon's UX writing practices](https://habr.com/ru/companies/ozontech/articles/821383/) · GOST R 7.0.12-2011 and GOST 7.12-93

The full list and what each source contributed are in [`sources.md`](skills/ru-text/references/sources.md). Alongside them, the tools: [Glavred](https://glvrd.ru), [Lebedev's Typograf](https://www.artlebedev.ru/typograf/), [Orfogrammka](https://orfogrammka.ru).

## Intellectual property notice

ru-text is an independent work of authorship by Arseniy Kamyshev. The rules in it are how the author understands Russian typography and editorial standards; that understanding formed over years of practice and of reading the sources listed above. All formulations are original; nothing is quoted verbatim. The underlying principles — typographic rules, grammatical norms, editorial technique — are not subject to copyright: Article 1259(5) of the Russian Civil Code, 17 USC §102(b), the Berne Convention.

The authors and publishers of the sources listed have not endorsed or reviewed this skill. The links are for the reader's convenience. Product names belong to their respective owners.

## Author

Arseniy Kamyshev — [nafigator@gmail.com](mailto:nafigator@gmail.com) · [Telegram](https://t.me/nafigator) · [GitHub](https://github.com/talkstream)

Next I want a Telegram bot and a browser extension. Ideas and remarks go to [issues](https://github.com/talkstream/ru-text/issues) or [discussions](https://github.com/talkstream/ru-text/discussions). Found a wrong rule? Write to me: the corpus grows on findings like that too. In the CHANGELOG I credit the person who found it.

[MIT](LICENSE) · [Privacy policy](PRIVACY_POLICY.md) · the skill makes no network calls and collects no data. This page was proofread by the current version of ru-text.

The name «ru-text», the mark «Т-каретка» and the mark files (the SVG versions `znak*.svg` and `zamok-*.svg` in `assets/brand/`, and every icon, favicon and preview image that carries it) are not licensed under MIT. The palette and `DESIGN.md` stay under MIT. See the [Name and Mark Policy](TRADEMARKS.md).
