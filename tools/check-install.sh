#!/bin/sh
# check-install.sh — the path tables of INSTALL.md and INSTALL.en.md say what tools/install-paths.tsv says.
#
#     tools/check-install.sh [root]      # default: the repository this script lives in
#
# Why it exists. install-paths.tsv is the one structural source of where each platform loads a
# skill from (its header says so), and the site's /install/ page reads it directly. The two
# INSTALL files are its other readers, and nothing bound them to it: a path re-read and fixed in
# the table, or in one language only, left the prose behind without a sound. On 08.12.2026 every
# path was re-read from the vendors' pages and the table and both files were edited by hand in
# one sitting; this gate turns the next such edit into a red build instead of a promise.
#
# Why a check and not a generator. The INSTALL tables carry qualifiers in two languages
# («да, в доверенном проекте», «the former `.windsurf/skills/` is still read») that the TSV does
# not hold. Generating the tables would drop them or move proofread prose into TSV columns. The
# check holds the invariant that matters — no path in a table without a row, no row without the
# path in a table — and leaves the wording to people.
#
# How it reads a table. A table is a run of lines that start with `|`; its FIRST line is its
# header, the `|---|` line is skipped, the rest are rows. The first cell of a row names the
# platform: the platform's name from the TSV, alone or followed by « (» («Windsurf (now Devin
# Desktop)»). A path is a backticked token that starts with `~/`, `$HOME/`, `${HOME}/` or `.`
# (double quotes around it and a leading `./` dropped) and has a `skills` segment; it is read up to that
# segment, `$HOME/` as `~/`. So `~/.codex/skills/ru-text/` and `"$HOME/.codex/skills"` are both
# `~/.codex/skills` — the error of 28.07 in the spellings a vendor page gives it. On a row that
# names no platform only a token ENDING in `skills` or `skills/` is read: `.claude/skills/ru-text`
# in a table about something else is a file, not an install path. Not read at all: another
# prefix («`$CONTINUE_HOME/skills/`», no TSV row can hold it), Windows and absolute spellings,
# and commands inside a cell — a command is prose to this check.
#
# What it checks, in each of INSTALL.md and INSTALL.en.md:
#   1 the common-directory table — the one whose HEADER names both `~/.agents/skills/` and
#     `.agents/skills/`: a row says yes in a column exactly when the TSV has that platform with
#     that path and no exactly when it does not; a cell that is neither is an error; every row
#     names a platform of the TSV (one with its own installer may appear, and must say no)
#   2 every other TSV path of a platform is named on a row of that platform, in either table;
#     a common directory counts only in the common table (a platform moved out of it is missing)
#   3 every path on any row, the common table's included, is a TSV path of that row's platform;
#     a row that names a path must name a platform
# Together 1 and 2 mean every path-served platform of the TSV appears in both files.
#
# Out of scope, on purpose: prose outside the tables (it quotes paths in sentences and commands,
# and a sentence is read, not matched); the Scope column and the qualifiers (wording, in two
# languages); the TSV's `read-on` and `source` columns. Table rows without a leading `|`, which
# GFM also renders, are not read: neither file writes one. A second table that repeats the common
# columns under another header is not the common table and is held only by rule 3.

set -eu
export LC_ALL=C

if [ $# -gt 0 ]; then ROOT=$1; else ROOT=$(cd "$(dirname "$0")/.." && pwd); fi
TSV=$ROOT/tools/install-paths.tsv
[ -f "$TSV" ] || { printf 'check-install: FAIL — %s is missing\n' "$TSV" >&2; exit 1; }

rows=$(awk -F'\t' '!/^#/ && $1 != "platform" && NF > 2 && $3 != "-"' "$TSV" | grep -c . || true)
[ "$rows" -gt 0 ] || { printf 'check-install: FAIL — %s has no path rows\n' "$TSV" >&2; exit 1; }

failed=0
for name in INSTALL.md INSTALL.en.md; do
  doc=$ROOT/$name
  if [ ! -f "$doc" ]; then
    printf 'check-install: FAIL — %s is missing\n' "$name" >&2
    failed=1
    continue
  fi
  awk -v doc="$name" '
    function trim(s) { gsub(/\302\240/, " ", s); gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    function err(msg) { printf "check-install: FAIL — %s:%d: %s\n", doc, FNR, msg > "/dev/stderr"; bad = 1 }
    function errend(msg) { printf "check-install: FAIL — %s: %s\n", doc, msg > "/dev/stderr"; bad = 1 }
    # The TSV platform a first cell names: the whole cell, or the name followed by « (».
    function platform_of(label,   p) {
      for (p in known) if (label == p || index(label, p " (") == 1) return p
      return ""
    }
    function verdict(cell) {
      if (cell ~ /^(да|yes)([ ,;]|$)/) return "yes"
      if (cell ~ /^(нет|no)([ ,;]|$)/) return "no"
      return ""
    }
    # Rule 3 over one row: every path on it belongs to the row platform p (label for messages).
    function paths_of_row(line, p, label,   tok, path) {
      while (match(line, /`[^`]*`/)) {
        tok = substr(line, RSTART + 1, RLENGTH - 2)
        line = substr(line, RSTART + RLENGTH)
        path = tok; sub(/^"/, "", path); sub(/"$/, "", path)
        if (index(path, "$HOME/") == 1) path = "~/" substr(path, 7)
        else if (index(path, "${HOME}/") == 1) path = "~/" substr(path, 9)
        sub(/^\.\//, "", path)
        if (path !~ /^(~\/|\.)/ || !match(path, /(^|\/)skills(\/|$)/)) continue
        if (p == "" && RSTART + RLENGTH - 1 < length(path)) continue
        path = substr(path, 1, RSTART + RLENGTH - 1); sub(/\/$/, "", path)
        if (p == "") { err("«" label "» names `" tok "` but is not a platform of install-paths.tsv"); continue }
        if (!((p SUBSEP path) in has)) err(p ": `" tok "` is not a path of " p " in install-paths.tsv")
        else if (!((p SUBSEP path) in common)) said[p SUBSEP path] = 1
      }
    }

    # ── the TSV ──────────────────────────────────────────────────────────────
    FNR == NR {
      n = split($0, f, "\t")
      if ($0 ~ /^#/ || f[1] == "platform" || n < 3) next
      known[f[1]] = 1
      if (f[3] == "-") next
      has[f[1] SUBSEP f[3]] = 1
      if (f[3] == "~/.agents/skills" || f[3] == ".agents/skills") common[f[1] SUBSEP f[3]] = 1
      else other[f[1] SUBSEP f[3]] = 1
      next
    }

    # ── the document ─────────────────────────────────────────────────────────
    { sub(/\r$/, "") }                            # CRLF files read like LF ones
    !/^\|/ { in_table = 0; in_common = 0; next }

    !in_table {
      # The first line of a table is its header. The common table is the one whose header names
      # both directories; which column is which is read from the header, not assumed.
      in_table = 1; ucol = 0; pcol = 0
      if (index($0, "`~/.agents/skills/`") || index($0, "`.agents/skills/`")) {
        n = split($0, c, "|")
        for (i = 2; i < n; i++) {
          if (index(c[i], "`~/.agents/skills/`")) ucol = i
          else if (index(c[i], "`.agents/skills/`")) pcol = i
        }
        if (ucol && pcol) { in_common = 1; found_common = 1 }
        else err("a table header names one of `~/.agents/skills/` and `.agents/skills/` but not both")
      }
      next
    }

    /^\|[ \t:|-]*$/ { next }                      # the |---|---| separator

    {
      n = split($0, c, "|")
      label = trim(c[2]); p = platform_of(label)
    }

    in_common {
      if (p == "") { err("the common table names «" label "», which is not a platform of install-paths.tsv"); next }
      for (k = 1; k <= 2; k++) {
        col = (k == 1) ? ucol : pcol
        path = (k == 1) ? "~/.agents/skills" : ".agents/skills"
        v = verdict(trim(c[col]))
        if (v == "") { err(p ": the `" path "/` cell «" trim(c[col]) "» is neither yes nor no"); continue }
        if (v == "yes" && !((p SUBSEP path) in has)) err(p ": the table says it reads `" path "/`, install-paths.tsv has no such row")
        if (v == "no" && ((p SUBSEP path) in has)) err(p ": the table says it does not read `" path "/`, install-paths.tsv says it does")
        if (v == "yes") said[p SUBSEP path] = 1
      }
    }

    { paths_of_row($0, p, label) }

    END {
      if (!found_common) errend("no common table (one whose header names `~/.agents/skills/` and `.agents/skills/`)")
      for (k in common) if (!(k in said)) {
        split(k, kp, SUBSEP)
        errend(kp[1] ": install-paths.tsv says it reads `" kp[2] "/`, the common table does not say yes")
      }
      for (k in other) if (!(k in said)) {
        split(k, kp, SUBSEP)
        errend(kp[1] ": `" kp[2] "/` is in install-paths.tsv and on no table row of " kp[1])
      }
      exit bad
    }
  ' "$TSV" "$doc" || failed=1
done

if [ "$failed" -ne 0 ]; then
  printf 'check-install: FAIL — the INSTALL tables and tools/install-paths.tsv disagree\n' >&2
  exit 1
fi
printf 'check-install: ok    INSTALL.md and INSTALL.en.md agree with the %d path rows of tools/install-paths.tsv\n' "$rows"
