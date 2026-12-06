# ru-text

[![License](https://img.shields.io/github/license/talkstream/ru-text?label=license&color=blue)](LICENSE) [![GitHub stars](https://img.shields.io/github/stars/talkstream/ru-text?style=flat&label=stars)](https://github.com/talkstream/ru-text)

[Русский](README.md) · [Install](https://github.com/talkstream/ru-text/blob/main/INSTALL.en.md) · [What changed](https://github.com/talkstream/ru-text/blob/main/CHANGELOG.md) · [Sources](skills/ru-text/references/sources.md)

## At a glance

- **What it is.** A Russian proofreading skill for AI agents. It checks typography, bureaucratic register and machine-written text, and shows the rule behind every edit.
- **Who it is for.** People who use an AI agent to write or edit Russian: authors, editors, UX writers, business correspondence.
- **Works in.** Claude Code, Codex and ChatGPT, Cursor, GitHub Copilot, Gemini CLI and others (full list under Install).
- **Open source.** MIT licence. The skill makes no network calls and collects no data.
- **Releases.** 35 releases since March 2026, as of 2 December 2026.
- **Adoption.** 314 GitHub stars as of 2 December 2026.
- **Listed in** [VoltAgent/awesome-agent-skills](https://github.com/VoltAgent/awesome-agent-skills), a curated list of agent skills with more than 37,000 stars.

<details>
<summary>สรุปภาษาไทย · Summary in Thai</summary>

- ru-text คือทักษะ (skill) ตรวจแก้ภาษารัสเซียสำหรับเอเจนต์ปัญญาประดิษฐ์ (AI Agent)
- ตรวจสอบการจัดวางตัวอักษร สำนวนภาษาราชการ และข้อความที่เขียนโดยเครื่อง และแสดงกฎเบื้องหลังการแก้ไขทุกจุด
- สำหรับผู้ที่เขียนหรือตรวจแก้ภาษารัสเซียด้วยเอเจนต์ AI
- ใช้งานได้ใน Claude Code, Codex และ ChatGPT, Cursor, GitHub Copilot, Gemini CLI และอื่นๆ
- ซอฟต์แวร์โอเพนซอร์ส สัญญาอนุญาตแบบ MIT ตัวทักษะไม่เรียกใช้งานเครือข่ายและไม่เก็บข้อมูลใดๆ
- ออกแล้ว 35 รีลีสตั้งแต่เดือนมีนาคม 2569 และมี 314 ดาว (stars) บน GitHub ณ วันที่ 2 ธันวาคม 2569
- อยู่ใน VoltAgent/awesome-agent-skills ซึ่งเป็นรายชื่อทักษะเอเจนต์ที่คัดสรรโดยผู้อื่น

</details>

Your AI agent is already putting your thoughts into Russian, and it shows: straight quotes where the language wants guillemets, a hyphen where it wants an em dash, "в целях повышения эффективности" ("with a view to increasing the efficiency of"), "Отличный вопрос!" ("Great question!"). The thought is yours; the voice is a machine's.

ru-text is a Russian proofreading skill for AI agents. It works inside the agent and, when you ask, cleans this up: typography, bureaucratic register, and seventeen tells of machine-written text (neuroslop). For every edit it gives you the fragment and the rule behind it.

Your words, your style and your tone it does not touch: those are not errors. And it will not rewrite your file until you ask it to.

## Install

In the Claude directory, ru-text installs with the button on the skill's page. The sentence below is for platforms without such a button: it installs the full build from the main branch, and in that build typography is always on.

Hand this sentence to your AI agent:

> Установи навык https://github.com/talkstream/ru-text глобально и вызывай его, когда работа идёт над качеством русского текста: вычитка, типографика, очистка от нейрослопа, редактура, UX-тексты, деловая переписка — или по прямому упоминанию ru-text.

*In English: install the ru-text skill globally and invoke it when the work is about the quality of Russian text — proofreading, typography, neuroslop cleanup, editing, UX copy, business correspondence — or when ru-text is named directly.* Hand your agent the Russian, not the translation.

That is usually enough: the agent knows where its platform keeps skills better than a year-old instruction does. It works in Claude Code, Codex and ChatGPT, Cursor, GitHub Copilot, Gemini CLI, Google Antigravity, Windsurf, Continue.dev, Cline, JetBrains Junie, OpenClaw and Notion.

If you would rather install with one terminal command, the installers are described in [INSTALL.en.md](https://github.com/talkstream/ru-text/blob/main/INSTALL.en.md#one-command), which covers the full build on the main branch.

In ChatGPT you do not need that sentence — there is a card in the plugin directory:

[![Install in ChatGPT and Codex](https://img.shields.io/badge/Install_in_ChatGPT_and_Codex-000000?style=for-the-badge)](https://chatgpt.com/plugins/plugins_6a6b66a0142c81918659256b4a12adba)

Open it and press the plus button. The skill then works in ChatGPT — in the browser, in the desktop app and on the phone. Codex runs it inside that same desktop app; in Codex CLI it is the sentence above that installs it.

The agent picks skills up when a session starts, so start a new one. Then try it on real text: give the agent a paragraph and ask it to "вычитай" ("proofread this"). What comes back is a corrected version and a list of edits. No list — the skill did not load; see [INSTALL.en.md](https://github.com/talkstream/ru-text/blob/main/INSTALL.en.md).

## What a day with it looks like

Three short moves.

**You write, you ask for a proofread.** "Вычитай это письмо" ("proofread this email"). Back comes the corrected text and a list: what was replaced and under which rule. You need not accept all of it — the rule is named, so there is something to argue with.

**The agent writes, and it cleans when the skill is invoked.** In text the agent writes at your request with ru-text, typography is applied silently: quotes, dashes, non-breaking spaces. That is a norm of writing, and it goes unannounced. Want typography every time? Add the line "Write Russian text with the ru-text skill" to your standing instructions: the CLAUDE.md file in Claude Code, project instructions or personal preferences in the Claude app.

**Before publishing, ask for a score.** "Оцени этот текст по ru-text" ("score this text with ru-text"): 0–10 across five dimensions, and every finding comes with a quotation and the rule. The score can be checked line by line and argued with.

Along with the score, the rubric prints what it did not measure: factual accuracy, fit with the audience, the author's voice, originality, effectiveness, conformity to the brief. Voice is not part of the score: 8.0 for a cautious text and 8.0 for a blunt one mean the same thing.

The two top labels, "Эталонный" ("Benchmark") and "Хороший" ("Good"), do not go to a document that stayed a chat transcript or was written for a search engine: such a text can be clean in every phrase and useless as a whole.

In Claude Code two of these moves have commands: `/ru-text:ru-check` for the analysis with a rule behind each finding, `/ru-text:ru-score` for the number. On the other platforms, asking in plain words is enough. Both commands run in your conversation, on the model you are talking to.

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

The skill takes bureaucratic register apart the same way: "в целях повышения эффективности взаимодействия" ("with a view to increasing the efficiency of interdepartmental interaction") becomes "чтобы отделы работали быстрее" ("so the departments work faster"); "осуществляется контроль" ("control is carried out") becomes "следит Петрова" ("Petrova is watching it"). Verbal nouns turn back into verbs, faceless oversight acquires a surname. The skill does not invent facts — it will ask you for the surname.

Beyond prose it knows interfaces and correspondence: a button names the action, "Отмена" ("Cancel") rather than "Нет" ("No"); an error says what happened and what to do next; a subject line leads with the business at hand; "довожу до сведения" ("I hereby bring to your attention") unfolds into "сообщаю" ("I am letting you know").

On a landing page and in documentation, "команда профессионалов" ("a team of professionals") gives way to something a reader can check, the conclusion moves to the top, and a link says where it leads.

## What you decide

**Your request outranks the rules.** Say "пиши разговорно" ("write it conversationally") and it will be conversational. Academic, legal, SEO, literary — the same. These are defaults, and a direct request from you cancels them.

**You issue the mandate.** The install sentence asks the agent to invoke the skill when the work is about the quality of Russian text, or when you name ru-text directly. Want it narrower: "вызывай ru-text, только когда я прошу вычитку" ("invoke ru-text only when I ask for a proofread"). Want it wider: "вызывай ru-text на любом русском тексте" ("invoke ru-text on any Russian text"). The agent follows your wording.

**Nothing is rewritten silently.** When it checks, the skill hands back the corrected version and a list of the changes; it edits your file only if you asked for that directly.

**Someone else's text stays theirs.** Quotations, code and third-party fragments inside your document are reproduced as they are: a remark about them, perhaps; an edit to them, never.

**One command turns it off.** In Claude Code — `/plugin`; on the other platforms, delete the skill directory.

## What it costs you in context

ru-text does not run the whole corpus over every paragraph — that would be waste, and you would be the one paying for it.

When the skill is invoked, one file is in context (4 kilobytes): the typography table and the most frequent stop-words. The references sit beside it and load only when needed. Say "вычитай" and the skill reads the whole corpus; in this build the corpus goes into your conversation's context, up to 280 kilobytes of references.

If your instructions ask the agent to check its own text (a line in CLAUDE.md, say), a fast pass runs: typography and stop-words — the things a single line decides. If five findings accumulate, or a tell of machine writing turns up, the pass expands into a full proofread on its own. The tells themselves it does not judge: each carries a carve-out naming where the device is legitimate, and the carve-outs are written in the addenda.md reference. By the skill's rules, the fast pass does not call itself a full proofread.

## The corpus

Over 2,000 linguistic atoms: rules, wrong → right pairs, dictionary entries and carve-outs. That is a lower bound, not an exact number, and the script [`tools/extract-atoms.sh`](https://github.com/talkstream/ru-text/blob/main/tools/extract-atoms.sh) on the repository's main branch counts it.

I used to type that number in by hand. It drifted apart across nine files, and in the note recording the fix I got even the number of files wrong. Now a script prints it.

The corpus sits in 10 reference files, and they load on demand. Open any of them and count the rules yourself.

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

## What's new in 2.11

This is the build for the Claude directory. It holds only the plugin's files, and ru-text does not switch on for every Russian text: you invoke it, or the agent does when the task is about text quality. To keep typography on at all times, add one line to your instructions, as described above. The `/ru-text:ru-check` and `/ru-text:ru-score` commands run in your conversation, on the model you are talking to, and the rule against writing to files is written in the commands themselves.

## What's new in 2.10

This release refreshes the README and gathers in one place the main points of versions 2.4–2.9.

- **In general and web text a percent sign is written flush against the number:** `100%`, not `100 %`. An ordinary space allows a line break, and the sign can end up at the start of the next line. The rule is written in the skill's typography table. The typography of the instructions themselves (a template with `100 %`, say) is a habit, not a request about style.
- **An ellipsis inside a sentence takes no space before it and a space after it.** At the start and at the end of a sentence the ellipsis sits flush against the word. An omission in a quotation is set the same way as a pause. The contradiction between the two ellipsis rules is resolved.
- **Digit grouping and the decimal comma no longer quarrel.** `1,500,000` has two commas: they go, and spaces take their place. The rule forbids removing a single comma: it may be a decimal fraction.
- **The full stop after a unit of measurement stays when it ends the sentence:** "Вес 5 кг." ("Weight 5 kg.") does not run into the next sentence.
- **A non-breaking space follows all eight one-letter words:** в, к, с, о, у, и, а, я. Short retellings of the rule kept dropping "я"; now the repository's check compares them with the rule.
- **An entry in the pleonasm table is a finding, not an automatic fix.** The extra word may carry a contrast, and then deleting it changes the meaning.

The full list is in the [CHANGELOG](https://github.com/talkstream/ru-text/blob/main/CHANGELOG.md).

## Updating

A one-shot install has no update mechanism: the agent installed the skill and forgot about it. There is one signal — the repository's releases: Watch → Custom → Releases. When a release notification arrives, ask your agent to update the skill. Re-running the copy command from the install is no use: it does not update but places the new version inside the old one. The commands for each platform are in [INSTALL.en.md](https://github.com/talkstream/ru-text/blob/main/INSTALL.en.md#updating).

In the Claude Code community marketplace, ru-text trails the current version by months. `claude plugins list` will show the version installed; if it is old, install the skill by copying: three commands in [INSTALL.en.md](https://github.com/talkstream/ru-text/blob/main/INSTALL.en.md#the-shared-directory).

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
