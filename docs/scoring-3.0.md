# What left the scoring rubric in 3.0, and why

Lines quoted here stood in `skills/ru-text/references/scoring.md` or `skills/ru-text/SKILL.md` up to 2.12.0. They left the corpus on 25.12.2026 (plan 24.12.2026,
steps 3.4–3.7).

## Claims no source supports

- «LLM-Rubric (ACL 2024): RMSE < 0.5; inter-rater reliability for Structure exceeded human judges (QWK 0.584 vs 0.541).» — the paper (arXiv 2501.00274) reports RMS
  error below 0.5 on a scale of 1–4 for user satisfaction with dialogues, after a network trained on human ratings; there is no QWK in it at all. `ru-score` is not
  calibrated, so the line argued against the score it was meant to support.
- «An SEO text scored 9.1 on Glavred without any real quality.» — no text, no date, no screenshot: a phantom attribution of our own (AD-13).
- «Five orthogonal dimensions cannot be optimized simultaneously without genuinely improving the text.» and «The only way to raise the score is to write better.» —
  asserted, never measured.
- «Readability formulas are unreliable: different formulas diverge by 2–3 grade levels on the same text (Zhou, Jeong, Green 2017). Texts revised for formula scores
  showed worse reader comprehension (Duffy & Kabance; Olsen & Johnson). 7 reasons to avoid readability formulas (UXmatters 2019).» — about formulas, not about a
  model judging by a rubric; the figure was not re-checked against the papers.
- «Hybrid penalty + bonus + non-compensatory floors: best architecture per analysis of sports judging (gymnastics, figure skating) and academic essay scoring
  systems.» — the analysis is not named.

## Lines that repeated another line

- «/ru-text:ru-score — quality score (0–10, 5 dimensions).» in `SKILL.md`: the skill has its own description, and the single-skill archive does not contain it.
- «Credits, source attribution» in the routing table: the header of the same file already names `sources.md`.
- «Quotes: «» primary, „“ nested» and «Ellipsis: … (single char)» in the checklist: both are rows of the typography table above it.

## The same lines as the atom map spells them

`tools/diff-atoms.sh` looks for the normalised text, without punctuation:

```
Credits source attribution | sourcesmd |
Ellipsis … single char
Hybrid penalty bonus non-compensatory floors best architecture per analysis of sports judging gymnastics figure skating and academic essay scoring systems
LLM-Rubric ACL 2024 RMSE 05 inter-rater reliability for Structure exceeded human judges QWK 0584 vs 0541
Quotes primary nested
Readability formulas are unreliable different formulas diverge by 2-3 grade levels on the same text Zhou Jeong Green 2017 Texts revised for formula scores showed worse reader comprehension Duffy Kabance Olsen Johnson 7 reasons to avoid readability formulas UXmatters 2019
The only way to raise the score is to write better
ru-textru-score - text quality score 0-10 5 dimensions
```
