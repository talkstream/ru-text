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
# What it checks, in each of INSTALL.md and INSTALL.en.md:
#   1 the common-directory table (the one whose header names `~/.agents/skills/`): a platform
#     says yes in a column exactly when the TSV has that platform with that path, and no exactly
#     when it does not; a cell that is neither is an error; every label is a TSV platform
#   2 every other TSV path of a platform is named — in backticks, with a trailing slash — on a
#     table line of that platform (its first cell starts with the platform's name)
#   3 every backticked skills directory on a table line belongs to that line's platform in the TSV,
#     and a table line that names one must name a TSV platform
# Together 1 and 2 mean every path-served platform of the TSV appears in both files.
#
# Out of scope, on purpose: prose outside the tables (it quotes paths in sentences and commands,
# and a sentence is read, not matched), and platforms with their own installer (path `-`: they
# have no path to state). The `read-on` and `source` columns are the TSV's own business.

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
      for (p in plat) if (label == p || index(label, p " (") == 1) return p
      return ""
    }
    function verdict(cell) {
      if (cell ~ /^(да|yes)([ ,;]|$)/) return "yes"
      if (cell ~ /^(нет|no)([ ,;]|$)/) return "no"
      return ""
    }

    # ── the TSV ──────────────────────────────────────────────────────────────
    FNR == NR {
      n = split($0, f, "\t")
      if ($0 ~ /^#/ || f[1] == "platform" || n < 3 || f[3] == "-") next
      plat[f[1]] = 1
      has[f[1] SUBSEP f[3]] = 1
      if (f[3] == "~/.agents/skills" || f[3] == ".agents/skills") common[f[1] SUBSEP f[3]] = 1
      else other[f[1] SUBSEP f[3]] = 1
      next
    }

    # ── the document ─────────────────────────────────────────────────────────
    !/^\|/ { in_common = 0; next }
    /^\|[ \t:|-]*$/ { next }                      # the |---|---| separator

    index($0, "`~/.agents/skills/`") > 0 && !in_common {
      # The common table header: find which column is the user path and which the project one.
      in_common = 1; found_common = 1; ucol = 0; pcol = 0
      n = split($0, c, "|")
      for (i = 2; i < n; i++) {
        if (index(c[i], "`~/.agents/skills/`")) ucol = i
        else if (index(c[i], "`.agents/skills/`")) pcol = i
      }
      if (!ucol || !pcol) err("the common table header does not name both `~/.agents/skills/` and `.agents/skills/`")
      next
    }

    in_common {
      n = split($0, c, "|")
      label = trim(c[2]); p = platform_of(label)
      if (p == "") { err("the common table names «" label "», which is not a platform of install-paths.tsv"); next }
      for (k = 1; k <= 2; k++) {
        col = (k == 1) ? ucol : pcol
        path = (k == 1) ? "~/.agents/skills" : ".agents/skills"
        if (!col) continue
        v = verdict(trim(c[col]))
        if (v == "") { err(p ": the `" path "/` cell «" trim(c[col]) "» is neither yes nor no"); continue }
        if (v == "yes" && !((p SUBSEP path) in has)) err(p ": the table says it reads `" path "/`, install-paths.tsv has no such row")
        if (v == "no" && ((p SUBSEP path) in has)) err(p ": the table says it does not read `" path "/`, install-paths.tsv says it does")
        if (v == "yes") said[p SUBSEP path] = 1
      }
      next
    }

    {
      # Any other table line. Only lines that name a skills directory are bound to a platform.
      line = $0; names = 0
      n = split($0, c, "|"); label = trim(c[2]); p = platform_of(label)
      while (match(line, /`[^`]*`/)) {
        tok = substr(line, RSTART + 1, RLENGTH - 2)
        line = substr(line, RSTART + RLENGTH)
        if (tok !~ /skills\/$/) continue
        names++
        path = substr(tok, 1, length(tok) - 1)
        if (p == "") { err("«" label "» names `" tok "` but is not a platform of install-paths.tsv"); continue }
        if (!((p SUBSEP path) in has)) err(p ": `" tok "` is not a path of " p " in install-paths.tsv")
        else said[p SUBSEP path] = 1
      }
    }

    END {
      if (!found_common) errend("no common table (a table line naming `~/.agents/skills/`)")
      for (k in common) if (!(k in said)) {
        split(k, kp, SUBSEP)
        errend(kp[1] ": install-paths.tsv says it reads `" kp[2] "/`, the common table does not say yes")
      }
      for (k in other) if (!(k in said)) {
        split(k, kp, SUBSEP)
        errend(kp[1] ": `" kp[2] "/` is in install-paths.tsv and on no table line of " kp[1])
      }
      exit bad
    }
  ' "$TSV" "$doc" || failed=1
done

if [ "$failed" -ne 0 ]; then
  printf 'check-install: FAIL — the INSTALL tables and tools/install-paths.tsv disagree\n' >&2
  exit 1
fi
printf 'check-install: ok    INSTALL.md and INSTALL.en.md name exactly the %d path rows of tools/install-paths.tsv\n' "$rows"
