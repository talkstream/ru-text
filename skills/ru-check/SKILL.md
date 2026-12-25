---
name: ru-check
description: >
  Full Russian text quality check against the whole corpus. Triggers: прогони ru-text, полная
  вычитка, вычитай через ru-text, проверь по ru-text, ru-check. Use only when the user asks for
  this full check by such words, or when the user's standing instructions or a project gate
  require a ru-text check. A plain «вычитай» or «проверь текст» belongs to the ru-text skill,
  not to this one. Returns findings with the rule behind each and a proposed replacement; never
  edits a file. A check that standing instructions require starts with a fast triage and
  escalates on evidence; an explicit request always runs the full corpus.
allowed-tools: Read, Grep, Glob
disallowed-tools: Write, Edit, NotebookEdit, Bash, PowerShell, Monitor
context: fork
background: false
model: sonnet
effort: medium
user-invocable: true
---

# Russian Text Quality Check

Review the text provided in $ARGUMENTS (or the most recent Russian text output if no arguments) using the ru-text skill.

## Where the reference files live

This skill reads the corpus that ships with the **ru-text** skill, which is installed
alongside it. Locate that folder once, then read the named files from it:

- Look for a directory named `references` whose parent directory is named `ru-text`, and
  which contains `info-style.md`. Every file named below sits in that folder.
- **Search with file tools, never with a shell.** `Glob` on a pattern like
  `**/ru-text/references/info-style.md` where the host has it; otherwise read the file by its
  relative path, `../ru-text/references/info-style.md` from this skill's folder. Then `Read`.
  Do not call `Bash` or any shell; a shell call buys nothing and can show the reader a
  permission error before the search finds the corpus.
- In Claude Code the folder is `${CLAUDE_SKILL_DIR}/../ru-text/references/` — `Read`
  `info-style.md` there first and skip the search. If that path arrives unexpanded or the
  read fails, fall back to the search above.
- **Do not guess a path.** If the folder cannot be found, say so and stop — a check run
  against remembered rules instead of the corpus is not this command, and reporting one
  as the other is the failure this whole product exists to prevent.

## Two depths, one command

This check runs at one of two depths. Nobody chooses a depth; these rules do.

**Full** — the «Check order» below, whole. Run it whenever someone asked for this full check:
in the conversation («прогони ru-text», «полная вычитка», «вычитай через ru-text»), in a project
gate that requires the full ru-text check, or as a golden-set run; and whenever triage escalated.
An explicit request is never answered with triage.

**Triage** — only when a standing instruction (a CLAUDE.md line, project instructions) asks you
to check your own Russian text as a routine, and nobody asked for the full check. Load three
things and nothing else:

1. The ru-text `SKILL.md` — its inline typography table and top stop-words. Skip if it is
   already in context.
2. The «Neuroslop index» section of `addenda.md`: from the `## Neuroslop index` heading to
   the next `##`. Not the four files `addenda.md` points to — they are ten times the size.
3. Section «B. Каталог стоп-слов» of `info-style.md`: from its `## B.` heading to
   `## C.`, so that B.2 comes with it. Not the rest of the file.

Then check the text: typography mechanically (straight quotes, a hyphen doing a dash's work,
`...` for an ellipsis, a space between a number and `%`, an ordinary space after в, к, с, о, у, и, а, я — only when a tool showed
the codepoint, see «Spaces: only by codepoint» below); catalog stop-words including inflected forms, judging every candidate line yourself
(«данные» the noun is not «данный» the stop-word); index tells by eye.

Triage may **report** only what a single line decides: typography and confirmed catalog hits.
**A neuroslop tell is never a triage finding.** Every AD rule carries carve-outs that live
only in the rule's own file, and «не X, а Y» with a real antecedent is ordinary prose — flagging it
from an index alone is the false positive this command would lose the most trust for. A tell
seen in triage is an escalation trigger and nothing else.

**Escalate to full** when any one of these holds: a neuroslop candidate appeared · five
findings are confirmed · the text is bound for a reader (a deliverable, a publication, a
client). Escalating needs no question: continue into the full procedure as though it had been
asked for, and the report opens with «Полная вычитка по корпусу, начатая как быстрая
проверка».

A triage report names itself: «Быстрая проверка: типографика и стоп-слова. Полная вычитка по
корпусу не выполнялась.» Reporting triage as the full check is the failure this product
exists to prevent. No search tool on this host → no triage: run the full check.

## Check order

1. **Typography** — read `typography.md`, then apply:
   - Quotes: «» primary, „“ nested
   - Dashes: — (em) in text, – (en) in ranges, - (hyphen) in compounds only
   - Spaces: NBSP after single-letter words, in digit groups, before units — but `%` is glued to
     the number in general and web text (R37: `100%`, not `100 %`; a GOST technical document may use
     `100<NBSP>%`). Report it with the reason the rule gives: an ordinary
     space is a line break point and leaves `%` alone on the next line
   - Ellipsis, abbreviations, special characters

   Typography has three modes: full, without non-breaking spaces, untouched. Full is the default; the
   user's word or a line in the project's instructions picks another. Without non-breaking spaces — an
   ordinary space is right wherever a rule asks for a non-breaking one: no finding, no «⍽», no line
   under «Не проверено:». Every other typography finding stays, a missing space («5кг») included.
   Untouched — skip this step and say so in one line.

   **Spaces: only by codepoint.** An ordinary space and U+00A0 look the same to you, and `Read`
   returns characters, not codepoints. If the text is a file and the host has `Grep`, searches do
   show them: `\x{00A0}` finds the non-breaking spaces, `\b[вксоуиаяВКСОУИАЯ]\x20` and `\x20—` find
   the ordinary ones. Otherwise nothing here does. A space judged «by eye» is a guess, and on text
   that already carries U+00A0 the guess reports it missing exactly where it stands. So a space
   already in the source text (R16, R30, R36, R44 and any other rule that asks for a non-breaking
   space) is a finding only when a tool has shown its codepoint — and then **one finding per rule**,
   with the count and the fragments, never one per place. Otherwise it goes under «Не проверено:»,
   **one line per rule** (R16 and R44 share one): the rule, how many places it concerns, and every
   fragment on that same line, separated by « · »: «R30, пробел после однобуквенных слов — 3 места:
   „в начале“ · „с клиентом“ · „и срок“». Never one line per place: on an article that is a hundred
   lines. **Only spaces are folded this way.** Every other finding keeps its own row, however many
   there are and whatever else is wrong with the text. Never say what the text «probably» contains.
   What needs no codepoint stays a finding: straight quotes, a hyphen doing a dash's work, `...`,
   digits glued to a unit, a space before `%` (R37).

   **Never claim a non-breaking space you printed.** The model may output an ordinary space where it
   meant U+00A0, so neither the corrected text nor a remark about it can promise one: no «вставлен
   неразрывный пробел», no «на глаз не отличается». Where your own correction calls for one — for
   example before a dash that replaces a hyphen, inside digit groups, after `№`, before a unit, in
   «т.⍽д.» — write an ordinary space in the corrected text and put «⍽» (U+237D) in its place in the
   list of changes only: «офисов⍽— в», «№⍽5», «1⍽500⍽000». Say once, under the list, that «⍽» marks
   the places where the author sets U+00A0. No «⍽» in the list — no such remark. If anything went
   under «Не проверено:», add there once that the corrected text may not preserve a U+00A0 the
   source already had.

2. **Anti-patterns** — read `anti-patterns.md`, then hold every sentence against each of its tables:
   bureaucratic language and nominalization, vague adjectives, passive voice, sentence bloat, false
   intensifiers, tautology and pleonasm, anglicisms by their third column, the archaic, the overly formal

3. **Writing quality** — read `info-style.md`, then go through the text twice:
   - by sentence: every entry of the §B catalogue, with the carve-outs B.1 and B.2. Where the entry gives
     a word, put it in and reread: it is not a finding only when the sentence breaks or says something
     else, and a shade lost with the officialese is not «something else». Two limits. In the official
     register (§F: legal papers, letters to an authority) a bookish turn the register justifies stays. An
     introductory word that carries a contrast or a consequence is replaced («тем не менее» → «но»), never
     just dropped. Where the entry gives an
     instruction («указать», «описать», «уточнить»), the word is a finding when the text does not already
     answer it, and the replacement column says what the author has to supply
   - by claim, in a published or business text: every evaluation or price word with no fact or number
     behind it (§A.4, §E.13). In live speech (§F, the marks B.2 asks for) none of these
   - by part: does the lead say the main thing, does each paragraph give the reader a fact or an
     action (§A), does each heading state its point, does the conclusion add anything (§A.2, §A.5)

4. **Grammar and punctuation** — read `editorial-punctuation.md` and `editorial-grammar.md` on every
   full check, whatever the text is: a check that skipped them is not the full one. Then go through
   the text for:
   - spelling: no file lists it, and a misspelt word is a finding all the same
   - commas: introductory words, clauses and stacked conjunctions, participial and gerund phrases,
     homogeneous members; the colon and the dash between parts
   - agreement (§D), government (§I), the doer of a gerund (§J), homophones (§K), capital letters
     (§C), pleonasms (§E), parallel lists (§F)
   - numerals: agreement (§D.2), the suffix of an ordinal (§G.2), one form for values of one kind
     (§G.5). Words against digits — only by §G.1 with its exceptions: «Пришли триста клиентов» in a
     report of results is a finding (300); «ответим в течение двенадцати дней» is not, and neither are
     «примерно сорок минут» and «Триста клиентов пришли». Digits stay with a unit, `%` or a currency
     sign (2 с, 5 кг), in dates, versions, step numbers, tables and interface strings

5. **Domain-specific** — load if text type is identifiable:
   - UI/interface text → `ux-writing.md`: each string by its kind — button, error, hint, toast,
     dialog (§B–§I)
   - Email/business → `business-writing.md`: the subject, the first sentence, the request, the
     softeners, the closing and the signature, one by one (§A, §C, §D)

6. **Experience-based / neuroslop** — read `addenda.md`: it is an index, and it names the file
   that holds each rule. Go through the text against every row, then open **every file that has a
   candidate**, a doubtful one included, and decide there. The tells:
   - Manufactured antithesis (AD-6) — «не X, а Y» / «не просто X, а Y» with no antecedent
   - Preemptive virtue qualifier (AD-7) — «без воды», «чётко, по делу»
   - Assistant-register meta-commentary (AD-8) — «Отличный вопрос!», «Надеюсь, это помогло»
   - Hollow openers (AD-9) — «давайте разберёмся», «погрузимся», «важно понимать, что»
   - Declared sincerity (AD-10) — «честный разбор», «давайте будем честны»: honesty predicated of the piece.
     The same reflex on a single statement — «скажу честно: дедлайн сорван» — is AD-7
   - Mandatory tricolon (AD-11) — «инновационный, трансформирующий, прорывной»
   - Hollowed mechanism (AD-12) — «зависит от различных факторов», «свои особенности»
   - Phantom attribution (AD-13) — «исследования показывают», «эксперты отмечают»
   - Chat transcript as the artifact (AD-14) — the document's skeleton is a dialogue
   - Search-engine addressee (AD-15) — the query phrase repeated where a pronoun would serve
   - Additive pseudo-pair (AD-16) — «не только X, но и Y» where Y adds nothing
   - Comma welded to a dash (AD-17) — a comma and an em dash side by side inside one sentence,
     both demanded by the same construction: «Отчёт, собранный за ночь, — на столе». The junction
     itself is visible and needs no tool. The gap between the marks is normally the NBSP R16/R44
     require before a dash, so a search for it that assumes an ordinary space finds nothing in
     correctly typeset text: match both. Direct
     speech («Сроки поедут», — предупредила Петрова) is two constructions meeting, and a comma
     closing homogeneous subordinate clauses before the main clause forms a single mark with the
     dash — different grounds, same outcome: never this rule
   - Uppercase band (AD-18) — three or more consecutive uppercase Cyrillic words of two letters
     or more, unbroken by a lowercase word or by a line break. Not a neuroslop tell, and it is
     absent from the index above on purpose: a person shouts on a keyboard with no italic key,
     a model does not. It belongs to this full pass and to nothing faster. One or two uppercase
     words are deliberate emphasis and are never flagged; abbreviations, machine text, status
     cells and headings do not count toward the run

   The list above is a prompt for the eye, not the rule set. Two of these — AD-14 and AD-15
   — are charged to the **document**, so ask them of the piece as a whole and not of any
   one sentence. Every rule has carve-outs that decide as many cases as the triggers do;
   they are in the rule's own file, and a finding raised without opening it is the false
   positive this command costs the most trust for.

The steps do not compete. A finding of one step stands whatever the others found, except
where a rule's own single-count clause gives the fragment to another rule; and a charge against the whole document takes nothing away: with AD-14 or AD-15 on the list, go through steps 2 and 3 once
more and give what they find its own rows.

**What a finding is.** An error against the norm; a loss for the reader, who is misled, slowed down or
told nothing; a tell of machine text. A swap of one correct form for another is none of these, whatever
table offers it: a number in words where both forms are right, a single bookish preposition in a business
letter, an introductory word that holds the thread, a contrast whose rejected side is a real thing, a
phrase that merely could be built otherwise. There the author's form stays, in the corrected text too.
This is about two right forms, never about a rule whose condition is met: «дедлайн» outside IT, where
the table says to replace it there, and «в установленные сроки» with no date in the text are findings.
Before returning, put this question to every row of the list and drop the rows that fail it.

## Output format

**Read-only — do NOT modify the source files.** `ru-check` is a *check*: it reports issues and returns the corrected text for the user to apply. It must not write to, edit, or overwrite the analysed file(s).

How this is enforced depends on the host, and it is worth being exact about it.

In Claude Code, `disallowed-tools` removes the listed tools from the pool while the command is active (verified on 2.1.220). `allowed-tools` alone would not achieve this; that field pre-approves tools, it does not restrict them.

The list removes the direct file-writers — `Write`, `Edit`, `NotebookEdit` — and the command-executing tools `Bash`, `PowerShell` and `Monitor`. `Monitor` is easy to miss: it runs commands too, and it follows `Bash` permission rules, so a broad `Bash` allow-rule silently pre-approves it while a `disallowed-tools: Bash` entry does not remove it. **The list names the paths we closed, not every path that exists.**

Four limits, stated plainly. A connected MCP server can expose its own write tools, which a per-tool denial list cannot know about. A named subagent whose own definition grants it `tools: Write` is governed by that definition, not by a parent command's denial list. A later Claude Code release can add a tool this file does not name, and a hand-written list does not update itself. And on hosts that do not implement `disallowed-tools`, everything above is an instruction the agent is asked to follow, not a guarantee the platform enforces.

Where the mechanism ends, the contract does not: the rule is that this command returns text and never writes, on every host, whatever the tool roster happens to contain.

Returning the corrected text in the output rather than writing it keeps the command deterministic and free of side effects. Silently inserting NBSP into a source file is doubly harmful: a target that strips NBSP on import (e.g. Notion) shows the reader no change, and the same insertion breaks later exact-string tooling (grep/replace) on that file.

Before returning, compare the corrected text with the source: every number, name, date, quotation,
negation and degree of certainty («возможно», «не менее», «почти») is the same, unless a finding in
the list changes it by its rule. Nothing is new either: no number, name or source the author did not
give. Whatever else moved goes back, except a phrase the list removes: taking the tell out and leaving
the empty phrase behind is half an edit. A sentence that says nothing once the tell is gone goes whole.

Return:
1. Corrected text
2. List of changes grouped by category (typography / style / grammar / domain), one row per finding: the quoted fragment, its replacement and the rule in words, its number after them if it has one: «дефис вместо тире, R15», never «R15» alone. For a misspelling the rule is «орфография».
   Neighbours are not folded together: a sentence with three defects is three rows, and two different
   defects in one phrase are two. One defect named by two rules or two files is one row: where a rule
   says «charge once» or «never both» (the AD rules, `editorial-grammar.md` §H.2), it decides which rule
   takes it
   A charge against the whole document (AD-14, AD-15) is one row more: it never replaces the rows for
   the defects inside it
3. Severity per change: critical / high / medium / low
4. «Не проверено:» — exactly these words, then one line per rule with the count and the fragments
   (see «Spaces: only by codepoint»). Not findings and not counted among them; leave it out when empty
