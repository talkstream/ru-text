---
version: alpha
name: ru-text
description: Brand tokens of ru-text. The front matter is the single source of the palette and the type; palitra.json and palitra.css are exported from it.
colors:
  paper: "#fbfbf8"
  paper-2: "#f4f3ee"
  ink: "#18181b"
  ink-soft: "#57534e"
  ink-faint: "#6f6a61"
  line: "#e7e4dd"
  accent: "#c4261d"
  night: "#18181b"
  night-2: "#232326"
  line-night: "#38383d"
  on-night: "#f4f3ee"
  on-night-soft: "#b9b5ad"
  accent-night: "#f0564a"
typography:
  wordmark:
    fontFamily: "Golos Text"
    fontSize: "72px"
    fontWeight: 700
    lineHeight: 1.1
    letterSpacing: "0em"
rounded:
  none: "0px"
---

## Overview

Direction «Т-каретка»: a dash (`ink`) over a text caret (`accent`), grid 16 × 16, module `u`, corners sharp. Paper and ink of the earlier site stay; one accent, vermilion, replaces the green / red pair.

## Colors

Thirteen tokens, two themes. `accent` is for the light theme only; on dark grounds only `accent-night` is used (`accent` on `night` is 3.07:1, not text). Besides the caret, links, the primary button and focus, the accent marks a few small site details (for example a link's line on hover, the wavy line under the place of an error, short ticks on rules, list markers, step numbers, the line of the current section); its share stays at most 3 %. `ink-faint` is for the light theme only: on dark grounds the faint text level is `on-night-soft` (`ink-faint` on `night` is 3.30:1, on `night-2` 2.92:1, not text). The contrast of every pair is listed in the brand book, section «Палитра».

## Typography

Golos Text (OFL), variable weight 400 to 900, self-hosted from the plugin repository. The word «ru-text» is set in 700, tracking 0, one colour. The monospace face is for code only.

## Shapes

Sharp: radius 0 everywhere in the mark and its tiles (`rounded.none`).

## Do's and Don'ts

- Do keep the gap between dash and caret at exactly 1u; do colour only the caret with the accent.
- Don't use `accent` on a dark ground; don't use violet or lavender; don't add a second accent.
