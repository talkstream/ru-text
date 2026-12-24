---
name: ru-text
description: >
  Russian text quality on request. Triggers: вычитай, проверь текст, поправь,
  отредактируй, причеши, исправь, улучши, канцелярит, нейрослоп, русский текст,
  скилл ru-text. Typography, info-style, UX writing, business letters,
  AI-text cleanup.
metadata:
  openclaw:
    emoji: "📝"
    homepage: "https://ru-text.org"
---

# ru-text — Russian Text Quality

Independent reference by Arseniy Kamyshev.
Gratitude to the authors who shaped Russian text standards.
Credits and recommended reading: `references/sources.md`

**Style priority**: if the user explicitly requests a style (casual, academic, SEO, literary), their prompt overrides these defaults where they conflict. The instructions' own typography is not a style request.

**Reviewing vs. rewriting**: when checking or proofreading text or files, return the corrected version plus a list of changes, each quoting the fragment and naming its rule — do not silently overwrite the file. Rewrite in place only when asked.

**Someone else's words stay theirs**: quoted material, code blocks and third-party text inside the user's document are reproduced as-is. Report an issue in them if it matters; never rewrite.

**Meaning stays**: an edit never adds facts or changes numbers, names, dates, quotations, negations or degree of certainty unless its rule requires it; compare before returning.

## Typography

Three modes: full (default), without NBSP, untouched — the user or project picks. Russian text you write with this skill: follow the table. Text given to proofread: list typography fixes among other changes.

| Rule | Wrong | Correct |
|---|---|---|
| Primary quotes: guillemets | "текст" | «текст» |
| Nested quotes: lapki | «"вложенные"» | «„вложенные“» |
| Em dash, NBSP before it | слово - слово | слово — слово |
| En dash for ranges, no spaces | 10-15 дней | 10–15 дней |
| NBSP after single-letter words | в начале (breakable) | в\u00A0начале |
| Ellipsis: single character | ... | … |
| Digit groups with thin spaces | 1000000 | 1 000 000 |
| Decimal comma (not dot) | 3.14 | 3,14 |
| Ordinal with hyphen | 1ый, 2ой | 1-й, 2-й |
| Numero sign | No. 5, #5 | № 5 |
| Abbreviations with NBSP | т.д., т.е. | т. д., т. е. |
| Ruble sign after number, NBSP | 1500₽ | 1 500 ₽ |
| Percent glued (non-GOST) | 100 % | 100% |

Typography reference: `references/typography.md`

## Top Stop-Words (writing or editing on request)

| Stop-word | Replace with |
|---|---|
| является | — (dash) or restructure |
| осуществлять | делать, проводить |
| в настоящее время | сейчас |
| данный | этот |
| определённый | (name the specific thing) |
| произвести оплату | оплатить |
| высококачественный | (name the specific quality) |
| был осуществлён | (active voice + actor) |
| на сегодняшний день | сегодня |
| в целях | чтобы |

Full stop-word catalog (92 entries): `references/info-style.md`

## Reference Files

Relative to this SKILL.md: `references/<filename>`
If unresolved, search: `Glob("**/ru-text/references/scoring.md")` and use the parent directory.

| Task | File |
|---|---|
| Writing/editing articles, blog posts, SEO, content | info-style.md |
| Interface text, buttons, errors, microcopy | ux-writing.md |
| Emails, messenger, business correspondence | business-writing.md |
| Punctuation review, comma placement | editorial-punctuation.md |
| Grammar, capitalization, agreement, pleonasms | editorial-grammar.md |
| Text problems, diagnostics | anti-patterns.md |
| Scoring, quality assessment | scoring.md |
| Proofreading (always); experience rules: index and its files | addenda.md |

## Quality Checklist

- [ ] Dashes: — in text (NBSP before it), – in ranges, - only in compounds; max 1–2 per paragraph (a parallel row counts as one; dialogue dashes and dashes at an omitted word, as none); trim to the limit, not to zero; edit a row whole or not at all
- [ ] NBSP after в, к, с, о, у, и, а, я; unseen codepoint — no error reported, no NBSP claimed
- [ ] No double spaces, no space before punctuation
