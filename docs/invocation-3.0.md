# 3.0: ru-text is invoked when the user asks

Until 2.10 the `ru-text` skill described itself as always on: «Typography silently on any
Russian output», a heading «Always-On: Typography», and for OpenClaw the loading switch
`metadata.openclaw.always: true`. Since 3.0 the skill runs when the user asks for it
(director's decision Р-5 Б of 06.12.2026, plan step 2.2). Two reasons:

- the director's complaint of 09.08.2026: «постоянно вызывается даже там, где не нужен, не так
  агрессивно пушить»;
- the directory rules of both large hosts. Anthropic asks for a narrow description that says
  what a skill does and when to call it, and forbids calling software the user did not ask for
  (directory policy 2A and 2D). OpenAI asks for «concise descriptions with clear scope and
  boundaries», because implicit selection depends on the description.

## What changed in the text

- `skills/ru-text/SKILL.md`: the description says «when the user asks»; the heading is
  «Typography»; the agent follows the typography table in the Russian text it writes with
  the skill; in text given for proofreading the fixes are listed with the other changes; when another task corrects
  the user's own text, the last line of the chat reply says so: «Типографика поправлена с ru-text»
  (director's word, 25.12.2026). The OpenClaw loading switch, always true until 2.10, is removed. The table itself is
  unchanged, row for row.
- `skills/ru-check/SKILL.md`: triage — the fast pass — runs only when a standing instruction
  of the user (a CLAUDE.md line, project instructions) asks the agent to check its own Russian
  text. An explicit request always runs the full corpus, as before.
- `skills/ru-text/agents/openai.yaml` keeps `allow_implicit_invocation: true`. With `false`,
  Codex would not pick the skill when the user writes «вычитай» in plain words, only after an
  explicit `$ru-text` (learn.chatgpt.com/docs/build-skills, read 07.12.2026). «When the user
  asks» is the description's job, not this switch's.
- Typography everywhere is still available: one standing instruction, «Русский текст пиши с
  навыком ru-text». Both READMEs say where to put it.

## One word, one skill

Until 2.10 «вычитай» stood in the descriptions of both `ru-text` and `ru-check`, and the host
picked between them. Since 3.0:

| Words | Skill | What comes back |
|---|---|---|
| вычитай, проверь текст, поправь, отредактируй, причеши, ru-text | `ru-text` | the corrected text and a list of edits |
| прогони ru-text, полная вычитка, вычитай через ru-text, проверь по ru-text, ru-check | `ru-check` | findings against the whole corpus, each with its rule; the file is never edited |
| оцени текст, ru-score, балл за текст | `ru-score` | a score from 0 to 10 |

Plain «вычитай» stays with `ru-text` because on claude.ai (a skill upload), on ClawHub and in other
single-skill catalogues only `ru-text` is installed, and there its description is the whole trigger
(`tools/check-version.sh`). ChatGPT and Codex install the plugin with all three skills.

## Routing suite

`tools/evals/` holds the cases and the pass rule, written before the first run. Results of the
runs are properties of one model on one host; they are recorded here and nowhere in the README
or the changelog.

Runs of 07.12.2026: Claude Code 2.1.337, `claude-sonnet-5-5`, two runs per case, `--ablation none`.

The first suite (11 negative, 14 positive cases; neighbour checks in four positive cases only):

| Tree | Negative runs with a ru-text skill | Positive runs routed to the expected skill | A neighbour skill answered too |
|---|---|---|---|
| 2.10.10 | 0 of 22 | 22 of 28 | 4 runs (plain «вычитай» went to `ru-check`) |
| 3.0, first edit | 0 of 22 | 26 of 28 | 1 run (`p04`, «Вычитай пост…» went to `ru-check`) |
| 3.0, `ru-check` names the boundary | 0 of 22 | 26 of 28 | 0 runs |

In the first two rows the neighbour column is a lower bound: those runs checked neighbours in four
cases, and most of their transcripts were not kept.

The extended suite, after the review of 07.12.2026 (neighbour checks in every positive case; `p15`,
a standing instruction «Русский текст пиши с навыком ru-text» plus a plain request to write a
letter; runs that end in an error do not count — there were none):

| Tree | Negative runs with a ru-text skill | Positive runs routed to the expected skill | A neighbour skill answered too | `p15` |
|---|---|---|---|---|
| 2.10.10 | 0 of 22 | 25 of 30 | 4 runs (`p01`, `p04` → `ru-check`) | 2 of 2 |
| 3.0 | 0 of 22 | 28 of 30 | 0 runs | 2 of 2 |

Proofreading always checks the neuroslop index (director's word of 07.12.2026: «проверку нейрослопа нужно
включать при „вычитай“ тоже»): the routing row for `addenda.md` says so, and case `p16` («Вычитай…» on a
text with machine-writing tells) requires the run to read `addenda.md`. On the 3.0 tree with `p16`: negatives
0 of 22, positives 30 of 32, neighbours 0, `addenda.md` read in 2 of 2 runs of `p16`.

The first edit failed rule 3 of the pass rule, and the description was corrected, not the rule:
the `ru-check` description now says that a plain «вычитай» or «проверь текст» belongs to `ru-text`.

What the suite shows and what it does not:

- On this host and this model the negative cases did not call the skill even with the 2.10
  description. Where the always-on wording did act is not measured here; the candidates are
  instructions that name ru-text and hosts that load the skill on every turn (OpenClaw's
  `always: true`). The negative half guards against a regression; it did not measure an
  improvement.
- `p08` («Перепиши без канцелярита») reached `ru-text` in 1 of 2 runs on 2.10.10 and in 0 to 1 of 2
  runs on the 3.0 trees: the model rewrites such text itself, without the skill. «Перепиши» is not a
  trigger, on purpose: the same word asks for code to be rewritten. Its two misses are the whole
  slack of rule 2 on the extended suite.
- `p15` shows that the README's recipe for typography everywhere works on this host and model; on
  other hosts it is not measured.

## Forked skills wait for their result; Codex metadata

`ru-check` and `ru-score` run in a forked subagent (`context: fork`). Claude Code runs such a skill in the
background unless the skill sets `background: false` (code.claude.com/docs/en/skills.md, the frontmatter
table, read 07.12.2026). Both set it: the user asked for findings or a score, and waits for them, so the
answer comes in the turn that asked, not as a later notification. The key acts only in Claude Code; the
directory build keeps `name`, `description` and `allowed-tools` only, so there the host's default holds.

`agents/openai.yaml` sets `policy.allow_implicit_invocation: true` (its default) and nothing else under
`policy`: a `products` field is not in the Codex skills documentation as of 07.12.2026
(developers.openai.com/codex/skills.md, «Optional metadata»), so we do not set one. `false` there would
mean only an explicit `$ru-text` calls the skill, which contradicts the trigger words in the description.
`short_description` in `agents/openai.yaml` and `agents/gemini.yaml` follows the 3.0 descriptor.

## A no-break space does not survive a chat reply

Measured 07.12.2026 (a `claude -p` call asking to repeat verbatim a string built with three U+00A0, standard input closed), Claude Code 2.1.337: Haiku 5.5
and Sonnet 5.5, asked through `claude -p` to repeat verbatim a string with three U+00A0, returned it with
none. In all 10 golden transcripts the assistant replies carry no U+00A0 while the inputs carry them. Where
the character is lost, in the model or in the serialisation, is not verified. So no skill can promise that
its reply contains a no-break space.

What the text now says, by surface:

- `ru-text`: quotes and dashes follow the table; a visible fix in the user's own text is named, in the list of
  changes or in one closing line, and a space alone is never a reason for that line; the READMEs claim no no-break
  space in a chat reply.
- `ru-check`: where its own correction introduces a no-break space (a dash in place of a hyphen, `№` in place
  of `No.`, a reformatted number), it marks the place with «⍽» (U+237D) in the table of changes only — the corrected text carries an ordinary space there so it can be pasted as is (director's word, 07.12.2026) — and says once
  that the marker stands for U+00A0. It never states that a space it printed is non-breaking. A space already
  in the source is judged only from a codepoint a tool has shown (`Grep` for `\x{00A0}` in a file); without that
  the places go to «Не проверено:».
- `ru-score` writes no corrected text and claims nothing about a written space.
