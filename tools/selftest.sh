#!/bin/sh
# selftest.sh — proves every tool in this directory can FAIL.
#
# A checker nobody has watched fail is a checker nobody has tested. Each case below
# corrupts a throwaway copy of the corpus in one specific way and asserts two things:
# that the tool exits non-zero, and that the SPECIFIC check it should have caught is the
# one that reported. Exit code alone is not enough — a mutation that happens to break a
# different check would pass a weaker test and leave the intended one unpinned.
#
# Corruption always happens in a copy under a temporary directory — the corpus and the
# baseline both. Several cases DO read the real corpus, read-only, to check assumptions
# the tools rest on (that it is still NFC, that the frozen section still parses). The real
# tree is a measurement subject and never a mutation subject; an earlier version of this
# header said it was never a test subject at all, which was not true of those cases.
#
# Run: tools/selftest.sh

set -eu
export LC_ALL=C

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMPROOT=$(mktemp -d "${TMPDIR:-/tmp}/ru-text-selftest.XXXXXX")
# The trap does two jobs, and the second exists because the first one hid a disaster: an EXIT
# handler RESETS the status, so a suite that aborted mid-run — `set -eu` on an unset name, a
# syntax error, a killed child — exited ZERO and every caller read it as a pass. `finished` is
# set on the last line of this file, so anything that stops the run short is reported here and
# exits non-zero. gates.sh ALSO requires the summary line, and that is not redundant: CI does
# not call gates.sh (.github/workflows/gates.yml runs this file directly), so a guard living
# only there would protect the local path and leave CI on the old footing.
finished=0
trap 'st=$?; rm -rf "$TMPROOT"; if [ "$finished" -ne 1 ]; then printf "selftest: ABORTED before the summary — the run did not finish\\n" >&2; exit 1; fi; exit $st' EXIT
trap 'rm -rf "$TMPROOT"; exit 130' INT TERM

pass=0
fail=0
# Initialised, and it was not. Under `set -eu` an unset name in $(( )) aborts bash 3.2 —
# which IS /bin/sh on macOS — and the EXIT trap then resets the status, so the suite died
# at case 145 printing no summary and exiting ZERO. gates.sh read that as a pass. The trigger
# is any `skip`, and the only live one fires when build-og --check fails: an OG rebuild would
# have turned the whole verification chain green-while-dead. Measured 10.08.2026.
#
# HELD BY: `gates.sh` requiring a summary line, which covers the CLASS — any abort, any
# cause — and has its own case. This initialisation itself is a latent arm: no `skip` fires
# on this tree locally (0 today), so removing the line changes nothing a case can see. It
# fires on CI, where dash tolerates the unset name anyway. Written down rather than left to
# be rediscovered by mutation.
skipped=0
note() { printf '  %s\n' "$1"; }
ok()   { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad()  { fail=$((fail + 1)); printf '  FAIL  %s\n' "$1"; }
# Counted separately and printed in the summary: a skipped case must never read
# as a passing one, and must never be invisible. §No silent caps.
skip() { skipped=$((skipped + 1)); printf '  skip  %s\n' "$1"; }

# ── the tree a case corrupts ──────────────────────────────────────────────────
# One template a run, and one folder that is brought back to it before every case. Every case used to
# get a folder of its own: 260 times a run 301 files were copied, a git repository was made, and in the
# end all of it was deleted. That was a quarter of the time of this suite and nineteen of every twenty
# file events it caused (29.12.2026).

# build_template <empty folder> — a self-contained repository slice: corpus, tools and baseline, all
# writable. Nothing here is allowed to fail in silence: a template short of a file would redden the
# cases below for a reason that no case is about.
build_template() {
  # The WHOLE skills tree, not just references/ and SKILL.md. The baseline counts atoms in
  # skills/ru-text/agents/*.yaml too, so a copy missing them starts eight atoms short and
  # any no-loss gate run against it fails for a reason that has nothing to do with the case.
  cp -R "$ROOT/skills" "$1/skills"
  cp -R "$ROOT/tools" "$1/tools"
  # Everything a checker reads has to be in the copy, or gates.sh fails inside a case for a
  # reason the case is not about. This list grows when a checker learns to read a new file:
  # check-version.sh added the manifests and the two READMEs. A file of the list that is gone from
  # the repository stops the run here, by its name.
  cp -R "$ROOT/.claude-plugin" "$ROOT/.codex-plugin" "$ROOT/.cursor-plugin" "$1/"
  mkdir -p "$1/.claude"
  # LICENSE and the policy files joined with check-listing.sh (item 11 wants a LICENSE; the
  # release-tree builder copies the rest).
  for f in gemini-extension.json openclaw.plugin.json README.md README.en.md INSTALL.md INSTALL.en.md .claude/CLAUDE.md \
           LICENSE SECURITY.md SUPPORT.md PRIVACY_POLICY.md PRIVACY_POLICY.ru.md TERMS.md TERMS.ru.md \
           TRADEMARKS.md TRADEMARKS.ru.md; do
    cp "$ROOT/$f" "$1/$f"
  done
  cp -R "$ROOT/notion" "$1/notion"
  # docs/ joined the list when the roadmaps stopped being exempt from the tell sweep: two of
  # them state the count in the present tense, so they are consumers, and a copy without them
  # fails every case with «does not say» — a failure about the fixture, not about the case.
  cp -R "$ROOT/docs" "$1/docs"
  # The images the manifests point at. check-assets.sh reads them, and a copy without them
  # reports every reference as missing — a failure about the fixture, not about the case.
  cp -R "$ROOT/assets" "$1/assets"
  # A repository, not just a directory: check-dogfood walks `git ls-files`, so a copy that
  # is not one fails inside every case for a reason no case is about. Its objects go into one pack:
  # loose, they are two hundred and forty more files to compare before every case.
  ( cd "$1" && git init -q . && git add -A && git repack -adq )
}

# own_copy <tree> — prints a new folder that holds the tree: for a copy that lives next to another one.
own_copy() {
  if own=$(mktemp -d "$TMPROOT/own.XXXXXX") && cp -R "$1/." "$own/"; then printf '%s' "$own"; return 0; fi
  echo "selftest: no copy of $1 was made" >&2
  return 1
}

# put_back <tree> <folder> [rsync options] — makes the folder the tree again, .git and all. By bytes, not
# by size and time: a case can change a byte and leave both as they were.
WAY_BACK='-ac --delete'
put_back() {
  mkdir -p "$2" && rsync ${3:-$WAY_BACK} "$1/" "$2/" >&2 && return 0
  echo "selftest: $2 was not brought back to $1" >&2
  return 1
}

# hand_out <tree> <folder> — brings the folder back to the tree and prints it. If that fails it prints
# nothing and fails, `d=$(fresh_copy)` fails with it, and set -e ends the run: a folder that did not come
# back never reaches a case. Without rsync every case gets a new copy, as it used to.
hand_out() {
  if [ "$rsync_here" -eq 0 ]; then own_copy "$1"; return; fi
  put_back "$1" "$2" || return 1
  printf '%s' "$2"
}
fresh_copy() { hand_out "$TEMPLATE" "$TMPROOT/case"; }

# same_tree <tree> <tree> — names, kinds, modes and bytes of everything, .git included; prints what differs
same_tree() {
  python3 -I - "$1" "$2" <<'PY'
import os, stat, sys
def tree(top):
    seen = {}
    for folder, dirs, files in os.walk(top):
        for path in [folder] + [os.path.join(folder, name) for name in dirs + files]:
            mode = os.lstat(path).st_mode
            body = os.readlink(path) if stat.S_ISLNK(mode) else open(path, "rb").read() if stat.S_ISREG(mode) else None
            seen[os.path.relpath(path, top)] = (mode, body)
    return seen
a, b = tree(sys.argv[1]), tree(sys.argv[2])
differ = sorted(path for path in set(a) | set(b) if a.get(path) != b.get(path))
print("\n".join(differ))
sys.exit(1 if differ or not a else 0)
PY
}

rsync_here=1
command -v rsync >/dev/null 2>&1 || { rsync_here=0; note "rsync is not here: every case gets a new copy of the tree, which is slower"; }
# `git commit` leaves `git maintenance` running behind it. In a folder of its own it was in nobody's way;
# in the one folder it could still be at work when the next case is handed the tree. Off for every git below.
n=${GIT_CONFIG_COUNT:-0}
export "GIT_CONFIG_COUNT=$((n + 1))" "GIT_CONFIG_KEY_$n=maintenance.auto" "GIT_CONFIG_VALUE_$n=false"
TEMPLATE=$TMPROOT/template
mkdir -m 700 "$TEMPLATE"
build_template "$TEMPLATE"

# expect_fail <case-name> <substring the output must contain> <dir>
# Runs check-frozen against the prepared copy and asserts it fails FOR THAT REASON.
expect_fail() {
  name=$1; needle=$2; d=$3
  out=$("$d/tools/check-frozen.sh" "$d" 2>&1) && status=0 || status=$?
  if [ "$status" -eq 0 ]; then
    bad "$name — check-frozen PASSED on corrupted input"
    return
  fi
  if printf '%s' "$out" | grep -qF "$needle"; then
    ok "$name"
  else
    bad "$name — failed, but not for the stated reason (wanted: $needle)"
    printf '%s\n' "$out" | sed 's/^/        /'
  fi
}

printf 'selftest: the folder a case is handed\n'

# Every case below is handed the same folder, so what one of them leaves in it must be gone before the
# next. Ten things a case can leave, each put back. Then five ways back that are broken, each noticed by
# the one of the ten it is blind to: without them the ten could pass over a way back that does nothing.

# handed_back <the case> — is the folder the template? A folder that is not is taken out of the way and a
# true copy is put in its place, so that the next of the ten does not answer for this one.
handed_back() {
  if out=$(same_tree "$TEMPLATE" "$d"); then ok "$1"; return 0; fi
  bad "$1 — it is not, and these differ:"
  printf '%s\n' "$out" | sed 's/^/        /'
  mv "$d" "$TMPROOT/not-the-template.$fail"
  mv "$(own_copy "$TEMPLATE")" "$TMPROOT/case"
}
spoil() { # spoil <what a case leaves> <folder>
  t=$2/skills/ru-text/references/typography.md
  case $1 in
    'a file that grew') printf 'x\n' >> "$2/README.md" ;;
    'a rewritten file') perl -i -pe 's/R1\./R2./' "$t" ;;
    'a changed byte, with the size and the time as they were')
      touch -r "$t" "$TMPROOT/when"; perl -e 'open F, "+<", $ARGV[0] or die; print F q(@)' "$t"; touch -r "$TMPROOT/when" "$t" ;;
    'files of its own') mkdir -p "$2/many/deep"; : > "$2/many/deep/f"; : > "$2/skills/.DS_Store" ;;
    'an empty folder') mkdir "$2/empty" ;;
    'a renamed file') mv "$2/LICENSE" "$2/gone.txt" ;;
    'a changed mode') chmod -x "$2/tools/gates.sh" ;;
    'a folder that is no repository') mv "$2/.git" "$2/.git-disabled" ;;
    'a file out of the index') git -C "$2" update-index --force-remove skills/ru-text/SKILL.md ;;
    'a commit') ( cd "$2" && printf 'x\n' >> README.md && git add -A && git -c user.name=selftest -c user.email=selftest@example.org -c commit.gpgsign=false commit -qm x ) ;;
    *) echo "selftest: spoil does not know «$1»" >&2; return 1 ;;
  esac
}
d=$(fresh_copy); handed_back "the first folder that is handed out is the template"
for left in 'a file that grew' 'a rewritten file' 'a changed byte, with the size and the time as they were' \
            'files of its own' 'an empty folder' 'a renamed file' 'a changed mode' \
            'a folder that is no repository' 'a file out of the index' 'a commit'; do
  d=$(fresh_copy); spoil "$left" "$d"
  if same_tree "$TEMPLATE" "$d" >/dev/null; then
    bad "$left — nothing was changed, so this case proves nothing"
    continue
  fi
  d=$(fresh_copy); handed_back "gone before the next case: $left"
done

broken_way() { # broken_way <what is wrong with it> <its rsync options> <what a case leaves>
  d=$(fresh_copy); spoil "$3" "$d"; put_back "$TEMPLATE" "$d" "$2"
  if same_tree "$TEMPLATE" "$d" >/dev/null; then
    bad "a way back that $1 went unnoticed over $3"
  else
    ok "a way back that $1 is noticed, by $3"
  fi
}
if [ "$rsync_here" -eq 1 ]; then
  broken_way "puts nothing back" '-acn --delete' 'a file that grew'
  broken_way "leaves what a case added" '-ac' 'files of its own'
  broken_way "looks at size and time" '-a --delete' 'a changed byte, with the size and the time as they were'
  broken_way "leaves .git alone" '-ac --delete --exclude=.git/' 'a file out of the index'
  broken_way "leaves the modes alone" '-ac --no-perms --delete' 'a changed mode'
else
  skip "rsync is not here: the five broken ways back were not tried"
fi

if out=$(hand_out "$TMPROOT/no-such-tree" "$TMPROOT/case" 2>/dev/null) || [ -n "$out" ]; then
  bad "a folder that was not brought back was handed out all the same"
else
  ok "a folder that was not brought back is not handed out"
fi
own=$(rsync_here=0; hand_out "$TEMPLATE" "$TMPROOT/case")
if [ "$own" != "$TMPROOT/case" ] && out=$(same_tree "$TEMPLATE" "$own"); then
  ok "without rsync a case gets a new folder with the same tree"
else
  bad "without rsync a case got $own, and it is not the tree:"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

d=$(fresh_copy)
if out=$(GIT_TRACE=1 git -C "$d" -c user.name=selftest -c user.email=selftest@example.org -c commit.gpgsign=false commit -qm x 2>&1) \
   && ! printf '%s' "$out" | grep -qE 'run_command: git (maintenance|gc) '; then
  ok "a commit in the folder leaves no git at work behind it"
else
  bad "a commit in the folder failed, or left a git at work behind it"
  printf '%s\n' "$out" | grep -E 'run_command|fatal|error' | sed 's/^/        /'
fi

# One folder, one name. A second name would be the same folder again and not a second tree: a case that
# needs two at once takes the other from own_copy. And the call stands alone, or its failure is swallowed.
one_name() { # one_name <the function, without its _copy> <the only variable it goes to>
  out=$(python3 -I - "$ROOT/tools/selftest.sh" "$1_copy" "$2" <<'PY'
import re, sys
path, name, var = sys.argv[1:]
right = 0
for n, line in enumerate(open(path, encoding="utf-8").read().split("\n"), 1):
    if line.lstrip().startswith("#"): continue
    here = len(re.findall(r"(?:^|;|\bdo|\bthen|\belse)\s*%s=\$\(%s\)\s*(?=;|$)" % (var, name), line))
    right += here
    if len(re.findall(r"\b%s\b(?!\(\))" % name, line)) > here: print("%d: %s" % (n, line.strip()))
if not right: print("no call was found: this case looks in the wrong place")
PY
)
  if [ -z "$out" ]; then
    ok "$1_copy goes to \$$2 and to nothing else"
  else
    bad "$1_copy must stand alone, as $2=\$($1_copy):"
    printf '%s\n' "$out" | sed 's/^/        /'
  fi
}
one_name fresh d
one_name rel r

printf 'selftest: check-frozen.sh\n'

# ── the control: an untouched copy must pass ──────────────────────────────────
# Without this the whole file could be passing because every case fails for some
# incidental reason, such as a broken copy step.
d=$(fresh_copy)
if "$d/tools/check-frozen.sh" "$d" >/dev/null 2>&1; then
  ok "an untouched copy passes"
else
  bad "an untouched copy FAILS — the harness itself is broken, ignore everything below"
  "$d/tools/check-frozen.sh" "$d" 2>&1 | sed 's/^/        /'
fi

# ── 1. file count ─────────────────────────────────────────────────────────────
d=$(fresh_copy)
rm "$d/skills/ru-text/references/sources.md"
expect_fail "a deleted reference file is caught" "references/ holds 13 .md files" "$d"

# ── 2. §B byte identity ───────────────────────────────────────────────────────
# A replacement reworded inside the frozen section. The paid MCP serves this string
# verbatim, so a silent edit here is a silent change to what customers are told.
d=$(fresh_copy)
sed 's/^осуществлять|.*/осуществлять|делать/' "$d/skills/ru-text/references/info-style.md" > "$d/t" \
  && mv "$d/t" "$d/skills/ru-text/references/info-style.md"
expect_fail "a byte changed inside §B is caught" "§B changed" "$d"

# ── 3. table header count ─────────────────────────────────────────────────────
# Drop one category's header row. The rows beneath it still parse, so the entry count
# is unchanged and only this check notices — which is exactly why it exists separately.
d=$(fresh_copy)
awk 'BEGIN { done = 0 } /^слово\|замена$/ && !done { done = 1; next } { print }' \
  "$d/skills/ru-text/references/info-style.md" > "$d/t" \
  && mv "$d/t" "$d/skills/ru-text/references/info-style.md"
expect_fail "a missing слово|замена header is caught" "7 table headers" "$d"

# ── 4. entry count ────────────────────────────────────────────────────────────
d=$(fresh_copy)
grep -v '^впрочем|' "$d/skills/ru-text/references/info-style.md" > "$d/t" \
  && mv "$d/t" "$d/skills/ru-text/references/info-style.md"
expect_fail "a deleted catalog row is caught" "91 catalog entries" "$d"

# ── 5. the probe row ──────────────────────────────────────────────────────────
# perl, not sed: the pattern and the replacement both contain the pipe that sed would
# need as its delimiter, and BSD sed's -i wants an explicit backup suffix.
d=$(fresh_copy)
perl -i -pe 's{^является\|тире / перестроить$}{является|тире}' \
  "$d/skills/ru-text/references/info-style.md"
expect_fail "a reworded probe row is caught" "probe row is" "$d"

# ── 5b. the root SKILL.md guard ───────────────────────────────────────────────
# The check added in v2.0 when the duplicate root file was removed. Without a case it is
# a check nobody has watched fire, which is how the DOC credit shipped dead.
d=$(fresh_copy)
cp "$d/skills/ru-text/SKILL.md" "$d/SKILL.md"
expect_fail "a returning root SKILL.md is caught" "registers ru-text twice" "$d"

# ── 6. the baseline itself ────────────────────────────────────────────────────
# A checker that reads its expectations from a file must fail loudly when the file has
# lost one, rather than quietly skipping the check it can no longer make.
d=$(fresh_copy)
grep -v '^catalog_entries=' "$d/tools/frozen.sha256" > "$d/t" && mv "$d/t" "$d/tools/frozen.sha256"
expect_fail "a baseline key gone missing is caught" "catalog_entries is not recorded" "$d"

# ── 6b. §E.1, the pleonasm table (since 2.8.0) ────────────────────────────────
# One case per check, each failing for its own stated reason.
d=$(fresh_copy)
perl -i -pe 's{^памятный сувенир\|сувенир\|.*$}{памятный сувенир|сувенир|souvenir}' "$d/skills/ru-text/references/editorial-grammar.md"
expect_fail "a byte changed inside §E.1 is caught" "§E.1 changed" "$d"

d=$(fresh_copy)
grep -v '^прейскурант цен|' "$d/skills/ru-text/references/editorial-grammar.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/references/editorial-grammar.md"
expect_fail "a deleted pleonasm row is caught" "53 pleonasm entries" "$d"

# Carve-out prose that happens to carry two pipes passes the row predicate. The gap between
# window rows and entries stays one — both grow — so only the absolute counts see it.
d=$(fresh_copy)
perl -i -pe 's{^wrong\|correct\|why$}{Проза: «дешевле|дороже» и «выше|ниже» правилом не ловятся.\n\nwrong|correct|why}' "$d/skills/ru-text/references/editorial-grammar.md"
expect_fail "prose with two pipes inside §E.1 is caught" "56 rows of §E.1" "$d"

d=$(fresh_copy)
perl -i -pe 's{^свободная вакансия\|вакансия\|.*$}{свободная вакансия|вакансия|free position}' "$d/skills/ru-text/references/editorial-grammar.md"
expect_fail "a reworded pleonasm probe row is caught" "pleonasm probe row is" "$d"

d=$(fresh_copy)
grep -v '^pleonasm_entries=' "$d/tools/frozen.sha256" > "$d/t" && mv "$d/t" "$d/tools/frozen.sha256"
expect_fail "a missing §E.1 baseline key is caught" "pleonasm_entries is not recorded" "$d"

# --print must refuse, not record an absence as the new truth.
d=$(fresh_copy)
grep -v '^свободная вакансия|' "$d/skills/ru-text/references/editorial-grammar.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/references/editorial-grammar.md"
if "$d/tools/check-frozen.sh" --print "$d" >/dev/null 2>&1; then
  bad "--print emitted a baseline from a §E.1 that lost its probe row"
else
  ok "--print refuses a §E.1 without its probe row"
fi

# ── 6c. the passive-voice table of anti-patterns.md ───────────────────────────
d=$(fresh_copy)
perl -i -pe 's{^Работа выполняется\|.*$}{Работа выполняется|Команда работает}' "$d/skills/ru-text/references/anti-patterns.md"
expect_fail "a byte changed inside the passive table is caught" "passive table changed" "$d"

d=$(fresh_copy)
grep -v '^Совещание проведено|' "$d/skills/ru-text/references/anti-patterns.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/references/anti-patterns.md"
expect_fail "a deleted passive row is caught" "9 passive entries" "$d"

d=$(fresh_copy)
perl -i -pe 's{^Passive\|Active$}{Проза: «было|стало» правилом не ловится.\n\nPassive|Active}' "$d/skills/ru-text/references/anti-patterns.md"
expect_fail "prose with one pipe inside the passive table is caught" "12 rows of the passive table" "$d"

d=$(fresh_copy)
perl -i -pe 's{^Было принято решение\|.*$}{Было принято решение|Мы решили}' "$d/skills/ru-text/references/anti-patterns.md"
expect_fail "a reworded passive probe row is caught" "passive probe row is" "$d"

d=$(fresh_copy)
grep -v '^passive_entries=' "$d/tools/frozen.sha256" > "$d/t" && mv "$d/t" "$d/tools/frozen.sha256"
expect_fail "a missing passive baseline key is caught" "passive_entries is not recorded" "$d"

d=$(fresh_copy)
grep -v '^Было принято решение|' "$d/skills/ru-text/references/anti-patterns.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/references/anti-patterns.md"
if "$d/tools/check-frozen.sh" --print "$d" >/dev/null 2>&1; then
  bad "--print emitted a baseline from a passive table that lost its probe row"
else
  ok "--print refuses a passive table without its probe row"
fi

# ── 6d. the AD trigger blocks (addenda-*.md) ───────────────────────────────────
AR=skills/ru-text/references
d=$(fresh_copy)
perl -i -pe 's{^- «различные факторы» / «ряд факторов»}{- «различные факторы» / «ряд причин»}' "$d/$AR/addenda-substance.md"
expect_fail "a byte changed inside a trigger block is caught" "AD trigger blocks changed" "$d"

# The heading travels with the block: renumbering a rule changes nothing inside its list, and
# only the checksum over heading + block sees it.
d=$(fresh_copy)
perl -i -pe 's{^## AD-12\. }{## AD-19. }' "$d/$AR/addenda-substance.md"
expect_fail "a trigger block moved to another rule number is caught" "AD trigger blocks changed" "$d"

d=$(fresh_copy)
grep -v '^- «исследования показывают»' "$d/$AR/addenda-substance.md" > "$d/t" && mv "$d/t" "$d/$AR/addenda-substance.md"
expect_fail "a deleted trigger item is caught" "61 items in the trigger blocks" "$d"

# A singular header turned plural drags its prose quotes into the window — only the plural
# count moves, the total stays 14.
d=$(fresh_copy)
perl -i -pe 's{^\*\*Trigger construction:\*\* `U\+002C`}{**Trigger constructions:** `U+002C`}' "$d/$AR/addenda-marks.md"
expect_fail "a singular trigger header turned plural is caught" "13 plural trigger blocks" "$d"

# The block is found by the heading of its rule (AD-4, AD-13), not by a line number: an
# insertion above it must not break the test.
# A new singular block — codepoint triggers the service does not read — moves only the total.
d=$(fresh_copy)
perl -i -pe 'if (/^## /) { $h = $_ } s{^(\*\*Trigger constructions:\*\*)$}{**Trigger construction:** a new codepoint trigger.\n\n$1} if $h =~ /^## AD-4\./' "$d/$AR/addenda-constructions.md"
expect_fail "a new singular trigger block is caught" "15 trigger blocks of either number" "$d"

# A top-level heading dropped between a rule and its block cuts the block off: the service no
# longer reads it, and neither does the window — checksum, block count and items all move.
d=$(fresh_copy)
perl -i -pe 'if (/^## /) { $h = $_ } s{^(\*\*Trigger constructions:\*\*)$}{## Sources\n\n$1} if $h =~ /^## AD-13\./' "$d/$AR/addenda-substance.md"
expect_fail "a trigger block cut off from its rule by a heading is caught" "11 plural trigger blocks" "$d"

d=$(fresh_copy)
perl -i -pe 's{^- «Отличный вопрос!» / }{- «Отличный вопрос» / }' "$d/$AR/addenda-voice.md"
expect_fail "a reworded trigger probe item is caught" "trigger probe item is" "$d"

d=$(fresh_copy)
grep -v '^trigger_items=' "$d/tools/frozen.sha256" > "$d/t" && mv "$d/t" "$d/tools/frozen.sha256"
expect_fail "a missing trigger baseline key is caught" "trigger_items is not recorded" "$d"

d=$(fresh_copy)
grep -v '^- «Отличный вопрос!»' "$d/$AR/addenda-voice.md" > "$d/t" && mv "$d/t" "$d/$AR/addenda-voice.md"
if "$d/tools/check-frozen.sh" --print "$d" >/dev/null 2>&1; then
  bad "--print emitted a baseline from trigger blocks that lost their probe item"
else
  ok "--print refuses trigger blocks without their probe item"
fi

# The header names how many sections are frozen byte-for-byte; the baseline must carry one
# checksum per extraction, or a section was added to one side only.
sections=$(grep -c '^section_[a-z0-9]*() {' "$ROOT/tools/check-frozen.sh" | tr -d ' ')
keys=$(grep -c '^section_[a-z0-9]*_sha256=' "$ROOT/tools/frozen.sha256" | tr -d ' ')
if [ "$sections" -eq "$keys" ] && [ "$keys" -gt 0 ]; then
  ok "one checksum per frozen section ($keys)"
else
  bad "frozen sections: $sections extractions, $keys checksums in frozen.sha256"
fi

# ── 7. the locale trap: a canary, reported per platform ───────────────────────
# Why LC_ALL=C is exported everywhere. Under a UTF-8 locale the BSD awk on macOS reports
# distinct Cyrillic strings as equal, and the catalog parser silently returns 84 of its 92
# entries. Reproduce there with:
#   printf 'ну|убрать\n' | awk '$0 == "слово|замена" { print "EQ" }'
#
# The first version of this case asserted the trap exists, full stop — and CI failed on
# its very first run, because gawk on the Linux runner is not affected. That was a
# property of one machine's awk stated as a property of every awk: the same
# over-quantification this project keeps having to correct, this time caught by a second
# platform instead of a reviewer. So the canary now reports what it finds and fails only
# on the outcome that would actually mislead someone — the trap having quietly vanished on
# a platform that used to have it, which is the day LC_ALL=C could be reconsidered.
# The probe needs a UTF-8 locale to be MEANINGFUL: with none installed the C locale is
# used silently, no match occurs, and "this awk is unaffected" is indistinguishable from
# "the experiment never ran". So the locale is checked first and an absent one is reported
# as what it is — an inconclusive probe — rather than as a clean bill of health.
utf8_locale=$(locale -a 2>/dev/null | /usr/bin/grep -iE '^(en_US|C)\.(utf-?8)$' | head -1 || true)
if [ -z "$utf8_locale" ]; then
  ok "no UTF-8 locale on this machine — the awk trap probe is inconclusive, LC_ALL=C stays"
  trap_probe=SKIP
else
  trap_probe=$(printf 'ну|убрать\n' | LC_ALL="$utf8_locale" awk '$0 == "слово|замена" { print "EQ" }' 2>/dev/null || true)
fi
case "$(uname -s)" in
  Darwin)
    if [ "$trap_probe" = "SKIP" ]; then
      :
    elif [ "$trap_probe" = "EQ" ]; then
      ok "the awk multibyte == trap is present on this platform, as expected (LC_ALL=C required)"
    else
      bad "the awk multibyte == trap is GONE on macOS — re-examine why LC_ALL=C is set, then update this case"
    fi
    ;;
  *)
    if [ "$trap_probe" = "SKIP" ]; then
      :
    elif [ "$trap_probe" = "EQ" ]; then
      bad "this platform's awk has the multibyte == trap too — widen the note in check-frozen.sh"
    else
      ok "no awk multibyte == trap on $(uname -s); LC_ALL=C stays for the platforms that have it"
    fi
    ;;
esac


printf 'selftest: extract-atoms.sh + diff-atoms.sh\n'

# expect_diff <case> <expected exit: 0|1> <needle or -> <old> <new> [map]
# The default map is EMPTY, not the repository's own. These cases compare snapshots of the
# current corpus against each other, and every row of the real map names an atom the
# current corpus no longer has — so in such a comparison every real row is legitimately
# STALE, and «identical snapshots pass» started failing the moment the map stopped being
# empty. What is under test here is diff-atoms on a synthetic pair; the real map is
# exercised for real by gates.sh, and by the cases below that pass their own fixture.
expect_diff() {
  name=$1; want=$2; needle=$3; o=$4; n=$5; m=${6:-$EMPTY_MAP}
  out=$("$ROOT/tools/diff-atoms.sh" "$o" "$n" "$m" 2>&1) && st=0 || st=$?
  if [ "$st" -ne "$want" ]; then
    bad "$name — exit $st, wanted $want"
    printf '%s\n' "$out" | sed 's/^/        /'
    return
  fi
  if [ "$needle" != "-" ] && ! printf '%s' "$out" | grep -qF "$needle"; then
    bad "$name — right exit, wrong reason (wanted: $needle)"
    printf '%s\n' "$out" | sed 's/^/        /'
    return
  fi
  ok "$name"
}

W=$(mktemp -d "$TMPROOT/atoms.XXXXXX")
EMPTY_MAP="$W/empty-map.tsv"
printf '# no rows: see the note above expect_diff\n' > "$EMPTY_MAP"
"$ROOT/tools/extract-atoms.sh" "$ROOT/skills/ru-text" > "$W/a.tsv"
"$ROOT/tools/extract-atoms.sh" "$ROOT/skills/ru-text" > "$W/b.tsv"

# Determinism. Hashes, ordering and text must not depend on the machine or the run —
# otherwise every future comparison is noise and the gate is unreadable.
if cmp -s "$W/a.tsv" "$W/b.tsv"; then
  ok "extract-atoms is deterministic across runs"
else
  bad "extract-atoms output differs between two runs of the same corpus"
fi

# ── the golden fixture ────────────────────────────────────────────────────────
# tools/testdata/corpus is a small corpus carrying one instance of every shape and every
# exclusion: frontmatter, an H1, both spellings of a table of contents, a Sources section,
# a bare a|b table with its header, a markdown table with its separator, a heading that IS
# a rule, a two-line До/После rule, a fenced specification, a --- separator, and a .yaml
# manifest. Its expected output is committed beside it.
#
# This is what pins ORDERING and the file:line column. Running the extractor twice on one
# machine cannot see a machine-dependent construct, and comparing against the live corpus
# would start failing legitimately at the first stage that moves a rule. A fixture keeps
# working forever, and two corruptions of extract-atoms that previously passed 22/22 are
# caught here.
if "$ROOT/tools/extract-atoms.sh" "$ROOT/tools/testdata/corpus" > "$W/fixture.tsv" 2>"$W/fixture.err"; then
  if cmp -s "$W/fixture.tsv" "$ROOT/tools/testdata/expected-atoms.tsv"; then
    ok "the fixture corpus extracts exactly as recorded ($(wc -l < "$W/fixture.tsv" | tr -d ' ') atoms)"
  else
    bad "the fixture corpus no longer extracts as recorded"
    diff "$ROOT/tools/testdata/expected-atoms.tsv" "$W/fixture.tsv" | head -12 | sed 's/^/        /'
  fi
else
  bad "extract-atoms failed on the fixture corpus"
  sed 's/^/        /' < "$W/fixture.err"
fi

# ── proof that extract-atoms itself can fail ──────────────────────────────────
# Every other extract-atoms case reads the pristine corpus and asserts a string is
# present, so none of them had ever been seen to fire — the probes could have been passing
# because grep matches, not because the control works. This removes one rule from a copy
# of the fixture and requires the extractor to notice.
FX=$(mktemp -d "$TMPROOT/fx.XXXXXX")
cp -R "$ROOT/tools/testdata/corpus" "$FX/corpus"
/usr/bin/grep -v '^осуществлять|делать$' "$FX/corpus/references/rules.md" > "$FX/t" \
  && mv "$FX/t" "$FX/corpus/references/rules.md"
"$ROOT/tools/extract-atoms.sh" "$FX/corpus" > "$FX/cut.tsv"
if cmp -s "$FX/cut.tsv" "$ROOT/tools/testdata/expected-atoms.tsv"; then
  bad "extract-atoms produced identical output after a rule was deleted — it cannot fail"
else
  ok "extract-atoms notices a deleted rule"
fi
expect_diff "the gate catches a rule deleted from the fixture" 1 "UNACCOUNTED" \
  "$ROOT/tools/testdata/expected-atoms.tsv" "$FX/cut.tsv"

# ── the exclusions are exclusions, and the inclusions are inclusions ──────────
# Named against the fixture rather than the live corpus so these stay meaningful when the
# corpus changes. Each line here was, at some point, wrong in the extractor.
fixture_has()    { if /usr/bin/grep -qF "$2" "$W/fixture.tsv"; then ok "fixture keeps $1"; else bad "fixture LOST $1 — wanted: $2"; fi; }
fixture_lacks()  { if /usr/bin/grep -qF "$2" "$W/fixture.tsv"; then bad "fixture leaked $1 — found: $2"; else ok "fixture drops $1"; fi; }
fixture_has   "a fenced specification"        "Оценка XX 10"
fixture_has   "a fenced table header"         "Измерение | Балл |"
fixture_has   "the SKILL.md description"      "это триггер активации"
fixture_has   "a yaml manifest descriptor"    "fixture descriptor"
fixture_has   "a heading that is a rule"      "Канцелярит bureaucratic"
fixture_has   "both halves of a two-line rule" "До Наша компания"
fixture_lacks "a table of contents"           "[A](#a)"
fixture_lacks "the other table of contents"   "Разметка](#"
fixture_lacks "a Sources section"             "атрибуция"
fixture_lacks "an H1 title"                   "Заголовок первого уровня"
fixture_lacks "a bare table header"           "слово|замена"
fixture_lacks "a markdown table header"       "Условие | Действие"


# Recall on the four shapes the reconnaissance flagged as easiest to lose. The probes are
# written in POST-normalisation form — punctuation is gone by then, so the frozen row
# «является|тире / перестроить» is stored as «является|тире перестроить». A first draft
# compared against the raw source lines and reported four losses that were not losses.
# Testing a tool against what it actually emits is the only version of this that means
# anything; testing it against what you assumed it emits reports on your assumptions.
probe_recall() {
  # cut's stderr is discarded: grep -q exits on the first match, cut takes SIGPIPE, and
  # GNU cut prints "write error: Broken pipe" where BSD cut is silent. The message is
  # noise either way, but noise in a gate's output teaches people to skim it.
  if cut -f3 "$W/a.tsv" 2>/dev/null | /usr/bin/grep -qF "$2"; then
    ok "extract-atoms keeps $1"
  else
    bad "extract-atoms LOST $1 — wanted a line containing: $2"
  fi
}
# a bare a|b row — the syntax five of the ten files use, which no markdown table parser sees
probe_recall "a bare-syntax table row"     "является|тире перестроить"
# a rule that exists ONLY as a heading: the stop-word taxonomy is written nowhere else
probe_recall "a heading-only rule"         "Канцелярит bureaucratic"
# the content half of a two-line rule, whose numbered line above it is only a label
probe_recall "a multi-line rule's content" "До Наша компания на протяжении долгих лет"
# a leading-pipe markdown row — the syntax the other four files use
probe_recall "a markdown table row"        "Форма обращения"

# Exclusions actually exclude.
if cut -f3 "$W/a.tsv" | grep -qE '^-+$'; then
  bad "extract-atoms emits bare separator lines"
else
  ok "extract-atoms drops separators and frontmatter delimiters"
fi

# A snapshot compared with itself must pass. This is the control that caught the tool
# reporting the entire corpus as lost: awk matched both arguments to the first pass when
# the two paths were identical.
expect_diff "identical snapshots pass" 0 "PASS" "$W/a.tsv" "$W/a.tsv"

# One rule gone, no map row: the whole point.
sed '$d' "$W/a.tsv" > "$W/short.tsv"
expect_diff "a deleted atom is caught" 1 "UNACCOUNTED" "$W/a.tsv" "$W/short.tsv"

# Reworded: fails unmapped, passes once someone writes down what happened.
H=$(head -1 "$W/a.tsv" | cut -f1)
{ sed '1d' "$W/a.tsv"; printf 'f00d000000000000000000000000000000000000\tSKILL.md:2\treworded\n'; } > "$W/re.tsv"
expect_diff "a reworded atom is caught with no map row" 1 "UNACCOUNTED" "$W/a.tsv" "$W/re.tsv"
printf '%s\tNORMALISED\tf00d000000000000000000000000000000000000\tselftest\n' "$H" > "$W/map-ok.tsv"
expect_diff "a mapped rewording passes" 0 "PASS" "$W/a.tsv" "$W/re.tsv" "$W/map-ok.tsv"

# A map row pointing at an atom that is not in the new snapshot is worse than none: it
# reads as accounted for.
printf '%s\tNORMALISED\t0000000000000000000000000000000000000000\tselftest\n' "$H" > "$W/map-broken.tsv"
expect_diff "a map row pointing nowhere is caught" 1 "BROKEN TARGET" "$W/a.tsv" "$W/re.tsv" "$W/map-broken.tsv"

# There is no DELETED disposition, and a map that tries to use one must say so out loud
# rather than silently ignoring the row.
printf '%s\tDELETED\tf00d000000000000000000000000000000000000\tselftest\n' "$H" > "$W/map-del.tsv"
expect_diff "a DELETED disposition is rejected" 1 "BAD DISPOSITION" "$W/a.tsv" "$W/re.tsv" "$W/map-del.tsv"

# A row that accounts for nothing means the map and the corpus have drifted apart.
printf 'abcabcabcabcabcabcabcabcabcabcabcabcabca\tMOVED\tf00d000000000000000000000000000000000000\tselftest\n' > "$W/map-stale.tsv"
expect_diff "a stale map row is caught" 1 "STALE MAP ROW" "$W/a.tsv" "$W/a.tsv" "$W/map-stale.tsv"

# The corpus is already NFC, which is why the extractor does not normalise it. If that
# ever stops being true the comparison starts depending on how a file was saved.
# ── every diagnostic diff-atoms can print, exercised ─────────────────────────
# None of the checks added after the panel had a case: not the DOC branches, not
# OVERSUBSCRIBED, not DUPLICATE MAP ROW. That is how a DOC fix shipped as dead code with
# the suite at 37/37 and the commit body announcing it closed. One case per diagnostic.
DG=$(mktemp -d "$TMPROOT/diag.XXXXXX")
printf 'a1b2c3\tf.md:1\tправило уехало в доки\nd4e5f6\tf.md:2\tостаётся\n' > "$DG/old.tsv"
printf 'd4e5f6\tf.md:2\tостаётся\n' > "$DG/new.tsv"
mkdir -p "$DG/docs"
# the documentation must carry the NORMALISED text, which is what UNACCOUNTED prints
printf '# перенесённые правила\n\nправило уехало в доки\n' > "$DG/docs/moved.md"

printf 'a1b2c3\tDOC\t%s/docs/moved.md\tпереехало в документацию\n' "$DG" > "$DG/map-doc.tsv"
expect_diff "a clean DOC row passes" 0 "PASS" "$DG/old.tsv" "$DG/new.tsv" "$DG/map-doc.tsv"

printf 'a1b2c3\tDOC\t%s/tools/testdata/expected-atoms.tsv\tотмычка\n' "$ROOT" > "$DG/map-snap.tsv"
expect_diff "a DOC row aimed at an atom snapshot is refused" 1 "DOC TARGET IS AN ATOM SNAPSHOT" \
  "$DG/old.tsv" "$DG/new.tsv" "$DG/map-snap.tsv"

printf 'a1b2c3\tf.md:1\tдубль\na1b2c3\tf.md:2\tдубль\na1b2c3\tf.md:3\tдубль\nd4e5f6\tf.md:9\tживой\n' > "$DG/many.tsv"
printf 'd4e5f6\tf.md:9\tживой\n' > "$DG/one.tsv"
printf 'a1b2c3\tMOVED\td4e5f6\tодна строка на три потери\n' > "$DG/map-over.tsv"
expect_diff "one map row cannot absorb three lost copies" 1 "TARGET OVERSUBSCRIBED" \
  "$DG/many.tsv" "$DG/one.tsv" "$DG/map-over.tsv"

printf 'a1b2c3\tMERGED\td4e5f6\tраз\na1b2c3\tMOVED\td4e5f6\tдва\n' > "$DG/map-dup.tsv"
expect_diff "two map rows for one hash are refused" 1 "DUPLICATE MAP ROW" \
  "$DG/many.tsv" "$DG/one.tsv" "$DG/map-dup.tsv"

# ── check-frozen --print, round trip and refusal ─────────────────────────────
# --print is documented as the only supported way to regenerate the baseline, and until
# now nothing ran it. Both directions: it reproduces the committed values exactly, and it
# refuses rather than recording an absence as the new truth.
d=$(fresh_copy)
if "$d/tools/check-frozen.sh" --print "$d" > "$d/printed" 2>"$d/printed.err"; then
  # a temp file rather than <(…): this script is /bin/sh, and process substitution is a
  # bash extension that dash on the CI runner does not have
  /usr/bin/grep -v '^#' "$ROOT/tools/frozen.sha256" | /usr/bin/grep . > "$d/committed"
  if diff -q "$d/committed" "$d/printed" >/dev/null; then
    ok "--print reproduces the committed baseline exactly"
  else
    bad "--print disagrees with tools/frozen.sha256"
    diff "$d/committed" "$d/printed" | sed 's/^/        /'
  fi
else
  bad "--print failed on an untouched copy"
  sed 's/^/        /' < "$d/printed.err"
fi

d=$(fresh_copy)
perl -i -pe 's{^является\|тире / перестроить$}{}' "$d/skills/ru-text/references/info-style.md"
if "$d/tools/check-frozen.sh" --print "$d" >"$d/out" 2>"$d/err"; then
  bad "--print emitted a baseline from a corpus missing the probe row"
elif /usr/bin/grep -q 'refusing to emit' "$d/err"; then
  ok "--print refuses a corpus that has lost the probe row"
else
  bad "--print failed, but not with the refusal message"
  sed 's/^/        /' < "$d/err"
fi

# ── the case-folding measurement, pinned ─────────────────────────────────────
# extract-atoms.sh states a number — six collapsed groups, five of them one rule in two
# files — as the reason case is not folded. A measured number in a comment is a promise;
# this is the case that keeps it honest. The arbiter made that the rule after two
# successive commits shipped a different wrong count in this very sentence.
if command -v python3 >/dev/null 2>&1; then
  folded=$(python3 - "$ROOT" <<'PYEOF'
import sys, glob, io, re, collections
R = sys.argv[1]
DASH = {'\u2014':'-','\u2013':'-','\u2212':'-','\u2012':'-','\u2015':'-'}
SP = {'\u00a0':' ','\u202f':' ','\u2009':' ','\t':' '}
def norm(s):
    s = s.replace('\u0451','\u0435').replace('\u0401','\u0415')
    s = ''.join(DASH.get(c, c) for c in s)
    s = ''.join(SP.get(c, c) for c in s)
    s = re.sub(r'[\u00ab\u00bb\u201c\u201d\u201e]', '', s)
    s = re.sub(r'^\|', '', s)
    s = re.sub(r'^ *[-*+] +', '', s)
    s = re.sub(r'^ *#+ +', '', s)
    s = re.sub(r'^ *(R[0-9]+|AD-[0-9]+(\.[0-9]+)?|[0-9]+)[.:)]? +', '', s)
    s = re.sub(r'[*_`]', '', s)
    s = re.sub(r'[!"#$%&()+,./:;<=>?@\[\]^{}~]', '', s)
    return re.sub(r' +', ' ', s).strip()
groups = collections.defaultdict(set)
files = sorted(glob.glob(R + '/skills/ru-text/references/*.md')) + [R + '/skills/ru-text/SKILL.md']
for f in files:
    for line in io.open(f, encoding='utf-8').read().split('\n'):
        if line.strip():
            n = norm(line)
            groups[n.lower()].add(n)
print(sum(1 for v in groups.values() if len(v) > 1))
PYEOF
)
  if [ "$folded" = "6" ]; then
    ok "case folding still collapses exactly 6 groups, as extract-atoms.sh states"
  else
    bad "case folding now collapses $folded groups, not the 6 extract-atoms.sh claims"
  fi
else
  bad "python3 is absent, so the folding figure in extract-atoms.sh is unverified here"
fi

# The interpreter is checked separately from the claim. Folded together, a machine with no
# python3 exited 127, landed in the else branch, and announced that the CORPUS had changed
# — a true-sounding sentence about the wrong file, with 2>/dev/null hiding the one line
# that would have said otherwise.
if ! command -v python3 >/dev/null 2>&1; then
  bad "python3 is absent, so the NFC assumption behind extract-atoms is unverified here"
# $ROOT arrives through argv, never interpolated into the source. Spliced in, a repository
# checked out into a directory whose name contains an apostrophe closes the string literal
# and runs whatever follows it — and the milder half is worse to debug: the interpreter
# raises, the else branch fires, and the selftest announces that THE CORPUS is no longer
# NFC. A true-sounding sentence about the wrong file. The folding check above already
# passes ROOT this way; this one did not.
elif python3 - "$ROOT" <<'PYEOF'; then
import unicodedata, glob, io, sys
R = sys.argv[1]
bad = [(f, i + 1)
       for f in glob.glob(R + '/skills/ru-text/references/*.md') + [R + '/skills/ru-text/SKILL.md']
       for i, l in enumerate(io.open(f, encoding='utf-8').read().split(chr(10)))
       if unicodedata.normalize('NFC', l) != l]
sys.exit(1 if bad else 0)
PYEOF
  ok "the corpus is still NFC (no normalisation step needed)"
else
  bad "the corpus is no longer NFC — extract-atoms must normalise, or comparisons will drift"
fi

printf 'selftest: check-version.sh\n'

# expect_version <case-name> <substring the output must contain> <dir>
expect_version() {
  name=$1; needle=$2; d=$3
  out=$("$d/tools/check-version.sh" 2>&1) && status=0 || status=$?
  if [ "$status" -eq 0 ]; then
    bad "$name — check-version PASSED on corrupted input"
  elif printf '%s' "$out" | grep -qF "$needle"; then
    ok "$name"
  else
    bad "$name — failed, but not for the stated reason (wanted: $needle)"
    printf '%s\n' "$out" | sed 's/^/        /'
  fi
}

d=$(fresh_copy)
if "$d/tools/check-version.sh" >/dev/null 2>&1; then
  ok "an untouched copy passes check-version"
else
  bad "an untouched copy FAILS check-version — the cases below mean nothing"
  "$d/tools/check-version.sh" 2>&1 | sed 's/^/        /'
fi

# One manifest moved and the rest did not: the exact shape of the v1.10.1 slip, where both
# READMEs advertised the previous release while the manifests were current.
d=$(fresh_copy)
# [^"]*, not [0-9.]*: on a pre-release tree the narrow class matches nothing, the sed
# no-ops, and this case passes or fails on whatever else is wrong with the copy.
sed 's/"version": "[^"]*"/"version": "9.9.9"/' "$d/gemini-extension.json" > "$d/v" && mv "$d/v" "$d/gemini-extension.json"
expect_version "one manifest out of step is caught" "version points disagree" "$d"

# A reader who follows INSTALL is held at the release it names: one line left behind is one reader left behind.
d=$(fresh_copy)
sed 's/ru-text#v[0-9.]*/ru-text#v1.0.0/' "$d/INSTALL.en.md" > "$d/v" && mv "$d/v" "$d/INSTALL.en.md"
expect_version "a pinned release left behind in INSTALL is caught" "INSTALL pins another release" "$d"

# A pre-release is a version like any other. The v2.0.0-rc.1 bump caught the prose pattern
# truncating the suffix — 2.0.0-rc.1 read as 2.0.0 — so a correct tree failed as an
# eight-way disagreement. This copy pins the fix after the release strips the suffix from
# the tree itself.
d=$(fresh_copy)
for m in .claude-plugin/plugin.json .claude-plugin/marketplace.json .codex-plugin/plugin.json \
         .cursor-plugin/plugin.json gemini-extension.json openclaw.plugin.json; do
  sed 's/"version": "[^"]*"/"version": "9.9.9-rc.1"/' "$d/$m" > "$d/v" && mv "$d/v" "$d/$m"
done
sed 's/\*\*Version:\*\* [^ ]*/**Version:** 9.9.9-rc.1/' "$d/.claude/CLAUDE.md" > "$d/v" && mv "$d/v" "$d/.claude/CLAUDE.md"
# The social image carries the major.minor line as a literal, and a real version bump moves
# it too — build-og.sh re-renders from this source. Leaving it behind would make this case
# fail for a reason it is not about, and would model a bump nobody should perform.
sed 's|class="ver">[0-9.]*<|class="ver">9.9<|' "$d/assets/og/og.html" > "$d/v" && mv "$d/v" "$d/assets/og/og.html"
# The commands that pin a release move with it as well.
for f in INSTALL.md INSTALL.en.md; do
  sed -E 's/(ru-text#|--ref )v[0-9]+\.[0-9]+\.[0-9]+/\1v9.9.9-rc.1/' "$d/$f" > "$d/v" && mv "$d/v" "$d/$f"
done
if "$d/tools/check-version.sh" >/dev/null 2>&1; then
  ok "a pre-release version agreeing at every point passes"
else
  bad "a pre-release version agreeing at every point FAILS — the prose pattern is truncating the suffix again"
  "$d/tools/check-version.sh" 2>&1 | grep -A9 'FAIL' | sed 's/^/        /'
fi

# A number a side branch already shipped. 2.11.0 went out from the `directory` branch; a
# main release that agreed at every point on 2.11.0 would pass every other check and still
# give two different trees one version.
d=$(fresh_copy)
for m in .claude-plugin/plugin.json .claude-plugin/marketplace.json .codex-plugin/plugin.json \
         .cursor-plugin/plugin.json gemini-extension.json openclaw.plugin.json; do
  sed 's/"version": "[^"]*"/"version": "2.11.0"/' "$d/$m" > "$d/v" && mv "$d/v" "$d/$m"
done
sed 's/\*\*Version:\*\* [^ ]*/**Version:** 2.11.0/' "$d/.claude/CLAUDE.md" > "$d/v" && mv "$d/v" "$d/.claude/CLAUDE.md"
sed 's|class="ver">[0-9.]*<|class="ver">2.11<|' "$d/assets/og/og.html" > "$d/v" && mv "$d/v" "$d/assets/og/og.html"
expect_version "a number the directory branch already shipped is refused on main" "taken by the directory branch" "$d"

# The prose copy is the half that actually went stale last time. Both READMEs dropped their
# prose version in favour of a badge that renders live from the releases API, so the one
# prose point left is the convention file — which is the one that went stale SECOND, after
# the READMEs were fixed.
d=$(fresh_copy)
sed 's/\*\*Version:\*\*/**Versionn:**/' "$d/.claude/CLAUDE.md" > "$d/v" && mv "$d/v" "$d/.claude/CLAUDE.md"
expect_version "a version line missing from the convention file is caught" "missing or duplicated" "$d"

# A trigger phrase dropped from the description. This is the failure the file exists for:
# on a host with no instruction file the description IS the trigger, so losing a phrase
# stops the skill firing for Russian-speaking users while every other gate stays green.
d=$(fresh_copy)
sed 's/вычитай, //' "$d/skills/ru-text/SKILL.md" > "$d/v" && mv "$d/v" "$d/skills/ru-text/SKILL.md"
expect_version "a lost trigger phrase is caught" "lost a trigger phrase" "$d"

# Present but pushed out of the head, where a truncating picker stops showing them.
d=$(fresh_copy)
python3 - "$d/skills/ru-text/SKILL.md" <<'PY'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = '  Russian text quality on request. Triggers: '
# An anchor that no longer matches turns the corruption into a no-op, and the case then fails
# with a misleading «PASSED on corrupted input» — it did, when 3.0 reworded the description.
# Refuse instead, naming the anchor.
assert s.count(old) == 1, 'fixture anchor not found: ' + old
s = s.replace(old,
              '  Russian text quality for typography, info-style, editorial, UX writing and\n'
              '  business correspondence, plus AI-text cleanup, on request. Triggers: ')
io.open(p, 'w', encoding='utf-8').write(s)
PY
expect_version "Russian phrases pushed past the head are caught" "past character" "$d"

# Over our own style budget.
d=$(fresh_copy)
python3 - "$d/skills/ru-text/SKILL.md" <<'PY'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = 'скилл ru-text.'
assert s.count(old) == 1, 'fixture anchor not found: ' + old
s = s.replace(old, old + ' ' + ('padding words to overflow the budget ' * 3))
io.open(p, 'w', encoding='utf-8').write(s)
PY
expect_version "a description over the budget is caught" "over our budget" "$d"

# Neither README states the size of SKILL.md any more: the rewrite dropped it, because a
# manifest's word count answers «did the author follow the spec», which is not a question a
# reader has. §4 of check-version stays and is self-activating — if a size claim ever returns,
# it is checked — so these cases BUILD the claim in the sandbox before corrupting it. Testing
# a checker against a claim the product no longer makes would be testing nothing at all.
add_size_claim() { # $1=dir  $2=words  $3=lines
  python3 - "$1/README.md" "$2" "$3" <<'PY'
import io, sys
p, w, l = sys.argv[1], sys.argv[2], sys.argv[3]
s = io.open(p, encoding='utf-8').read()
anchor = '## Обновление'
assert s.count(anchor) == 1, 'anchor moved; fix the fixture'
s = s.replace(anchor, '## Технические детали\n\n- SKILL.md: %s слов, %s строк\n\n' % (w, l) + anchor, 1)
io.open(p, 'w', encoding='utf-8').write(s)
PY
}

skill_words() { python3 -c "import io,re,sys;print(len(re.findall(r'[^ \t\n\r\f\v]+', io.open(sys.argv[1], encoding='utf-8').read())))" "$1/skills/ru-text/SKILL.md"; }
skill_lines() { grep -c '' "$1/skills/ru-text/SKILL.md"; }

# Word count wrong, line count right.
d=$(fresh_copy)
add_size_claim "$d" 999 "$(skill_lines "$d")"
expect_version "a stale SKILL.md word count is caught" "states the size of SKILL.md wrongly" "$d"

# Line count wrong, word count right — pinned separately, because a comparison that looked
# only at words passed this and left the selftest green.
d=$(fresh_copy)
add_size_claim "$d" "$(skill_words "$d")" 42
expect_version "a stale SKILL.md line count is caught" "states the size of SKILL.md wrongly" "$d"

# Two lines stating the size. §1 of this file has lived by «exactly once» since v1.10.1 and
# §4 did not inherit it; it now allows none or one and refuses two.
d=$(fresh_copy)
add_size_claim "$d" 999 42
add_size_claim "$d" 888 41
expect_version "a second line stating the size is caught, not silently ignored" "want at most 1" "$d"

# The file grows and a claim that was correct when written stops being true. This is the
# failure that will actually happen: SKILL.md is edited far more often than the sentence.
d=$(fresh_copy)
add_size_claim "$d" "$(skill_words "$d")" "$(skill_lines "$d")"
printf '\n- A line added to SKILL.md long after the README stopped being re-read.\n' >> "$d/skills/ru-text/SKILL.md"
expect_version "SKILL.md growing past its stated size is caught" "states the size of SKILL.md wrongly" "$d"


printf 'selftest: check-dogfood.sh\n'

expect_dogfood() { # $1=case-name $2=needle $3=dir
  name=$1; needle=$2; d=$3
  out=$(cd "$d" && ./tools/check-dogfood.sh 2>&1) && status=0 || status=$?
  if [ "$status" -eq 0 ]; then
    bad "$name — check-dogfood PASSED on corrupted input"
  elif printf '%s' "$out" | grep -qF "$needle"; then
    ok "$name"
  else
    bad "$name — failed, but not for the stated reason (wanted: $needle)"
    printf '%s\n' "$out" | sed 's/^/        /'
  fi
}

# The word guard, and it exists because the word came back. «онбординг» was written into the
# README's description of ux-writing.md, corrected when a check found the file has no such
# section, and written back in during a rewrite two days later. Numbers had a guard; names did
# not.
d=$(fresh_copy)
python3 - "$d/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = 'уведомления, диалоги подтверждения'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, 'уведомления, онбординг'))
PYEOF
expect_dogfood "a file credited with a section it does not have is caught" "does not contain it" "$d"

# The install prompt, quoted in three files. The divergence this catches was invisible: a
# typography normaliser put two non-breaking spaces inside the copyable command, so the README
# stopped matching the string tools/probe-install.sh hands a fresh agent — and the probe began
# testing a string we do not publish. Two non-breaking spaces are exactly the mutation.
d=$(fresh_copy)
python3 - "$d/README.md" <<'PYEOF'
import io, re, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
m = re.search(r'Установи навык.*?ru-text\.', s, re.S)
assert m, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(
    s.replace(m.group(0), m.group(0).replace('\u00a0вызывай', '\u00a0\u00a0вызывай', 1), 1))
PYEOF
expect_dogfood "an install prompt that drifted between files is caught" "must quote it identically" "$d"

# The three example requests, stated in four places. A request reworded in the Codex
# `defaultPrompt` only, or in the portal card only, or an English translation that drifted,
# must stop the gate; the untouched copy passing is the control (checked above).
d=$(fresh_copy); sed 's/"Оцени текст от 0 до 10"/"Оцени текст по шкале"/' "$d/.codex-plugin/plugin.json" > "$d/t" && mv "$d/t" "$d/.codex-plugin/plugin.json"
expect_dogfood "an example request reworded in the Codex defaultPrompt only is caught" "README.md vs .codex-plugin/plugin.json defaultPrompt" "$d"
d=$(fresh_copy); sed 's/«Прогони ru-text по этому письму»/«Прогони ru-text по письму»/' "$d/docs/directory-card.md" > "$d/t" && mv "$d/t" "$d/docs/directory-card.md"
expect_dogfood "an example request reworded in the portal card only is caught" "docs/directory-card.md (RU) vs README.md" "$d"
d=$(fresh_copy); sed 's/("score this text from 0 to 10")/("rate this text")/' "$d/docs/directory-card.md" > "$d/t" && mv "$d/t" "$d/docs/directory-card.md"
expect_dogfood "an English translation that drifted between README.en.md and the card is caught" "English translations" "$d"

# The two install guides, which nothing compared. `62a164f` corrected «re-running the command
# updates it» in INSTALL.md and not in INSTALL.en.md, and the English half carried the
# disproved instruction for eleven days while the English README began asserting it was fixed.
# Prose translates; COMMANDS do not, so the set of commands each file quotes must be the same,
# and a command that exists in one guide and not the other is a half-applied correction.
d=$(fresh_copy)
python3 - "$d/INSTALL.en.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = 'rsync -a --delete ru-text/skills/ru-text/ ~/.agents/skills/ru-text/'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, 'cp -r ru-text/skills/ru-text ~/.agents/skills/'))
PYEOF
expect_dogfood "a command that exists in one install guide and not the other is caught" \
  "the install guides quote different commands" "$d"


# The golden set's own size, stated in prose. Two AD-17 cases landed and the figure stayed at
# 22 — a hand-maintained number in the file that documents the measurement, which is the defect
# this release spent two days removing from the READMEs.
d=$(fresh_copy)
mkdir -p "$d/tools/golden/99-a-case-nobody-counted"
: > "$d/tools/golden/99-a-case-nobody-counted/text.md"
expect_dogfood "a golden case the README did not count is caught" "cases and holds" "$d"

# The noun agrees with the numeral, and the guard used to hard-code one form. At 28 the file
# correctly says «текстов», the pattern wanted «текста», and the guard reported «no longer
# states how many cases the set holds» — failing on correct Russian, in the repository whose
# subject is correct Russian. The case pins the READING, not the agreement: whatever form the
# prose takes, the guard must come back with the NUMBER and compare it.
d=$(fresh_copy)
python3 - "$d/tools/golden/README.md" <<'PYEOF'
import io, re, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
# «Все 21 текст» — the singular form, which no fixed «текста» pattern can see.
io.open(p, 'w', encoding='utf-8').write(re.sub(r'Все[\s\u00a0]+[0-9]+[\s\u00a0]+текст(а|ов)?',
                                               'Все 21 текст', s, count=1))
PYEOF
expect_dogfood "a size stated in another numeral agreement is still read" "says 21 cases" "$d"

# The word budget for the one file loaded on every turn. It was stated twice in the convention
# file and checked nowhere, and it was FALSE while it stood: «under 600 words» over a file of
# 615. A budget nobody can fail is not a budget. Two cases, one per direction: the count must
# be read against the stated number, and a missing statement must not read as «within budget».
d=$(fresh_copy)
python3 - "$d/skills/ru-text/SKILL.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
io.open(p, 'w', encoding='utf-8').write(s + '\n' + ('padding word ' * 200) + '\n')
PYEOF
expect_dogfood "a SKILL.md over its stated budget is caught" "over the stated budget" "$d"

d=$(fresh_copy)
python3 - "$d/.claude/CLAUDE.md" <<'PYEOF'
import io, re, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
io.open(p, 'w', encoding='utf-8').write(re.sub(r'at most \*\*[0-9]+ words\*\*', 'as small as it can be', s, count=1))
PYEOF
expect_dogfood "a budget removed from the convention file is caught" "no longer states a word budget" "$d"

# The count must not depend on the machine. On 02.12.2026 the CI runner's GNU wc started to split words
# at no-break spaces and read SKILL.md as 655 words while the Mac read 650. Twenty words joined by a
# no-break space are appended and the budget is set to the count that treats them as one word each:
# a checker that splits at the no-break space reads twenty words over and fails here.
d=$(fresh_copy)
python3 - "$d" <<'PYEOF'
import io, os, re, sys
d = sys.argv[1]
skill = os.path.join(d, 'skills', 'ru-text', 'SKILL.md')
conv = os.path.join(d, '.claude', 'CLAUDE.md')
s = io.open(skill, encoding='utf-8').read() + '\n' + ('a\u00a0b ' * 20) + '\n'
io.open(skill, 'w', encoding='utf-8').write(s)
words = len(s.encode('utf-8').split())
c = io.open(conv, encoding='utf-8').read()
io.open(conv, 'w', encoding='utf-8').write(re.sub(r'at most \*\*[0-9]+ words\*\*', 'at most **%d words**' % words, c, count=1))
PYEOF
out=$(cd "$d" && ./tools/check-dogfood.sh 2>&1) || true
if printf '%s' "$out" | grep -qF "within the stated budget"; then
  ok "words joined by a no-break space count as one word on every machine"
else
  bad "words joined by a no-break space are counted apart — the budget reads differently per machine"
  printf '%s\n' "$out" | grep -F "budget" | sed 's/^/        /'
fi

d=$(fresh_copy)
if (cd "$d" && ./tools/check-dogfood.sh >/dev/null 2>&1); then
  ok "an untouched copy passes check-dogfood"
else
  bad "an untouched copy FAILS check-dogfood — the cases below mean nothing"
  (cd "$d" && ./tools/check-dogfood.sh 2>&1) | sed 's/^/        /'
fi

# A consumer left behind when the catalogue moves. This is the defect the checker exists
# for: four files went stale unnoticed the last time the number changed.
d=$(fresh_copy)
sed 's/Full stop-word catalog (92 entries)/Full stop-word catalog (91 entries)/' \
  "$d/skills/ru-text/SKILL.md" > "$d/v" && mv "$d/v" "$d/skills/ru-text/SKILL.md"
expect_dogfood "a consumer left behind is caught" "and these do not" "$d"

# A claim nobody registered. The explicit list is only safe because this guard exists.
d=$(fresh_copy)
# A file NOT on the list: appending to README.md would prove nothing, because the guard
# skips listed files by design.
printf 'The catalogue holds 92 entries.\n' > "$d/CONTRIBUTING.md"
( cd "$d" && git add -A ) >/dev/null 2>&1
expect_dogfood "an unregistered claim is caught" "no claim is registered" "$d"

# The same digits as the tail of a decimal are not a claim: a contrast ratio «2.92:1» sits in
# the published palette notes. Without this control the guard above could be widened to
# anything and still stay red on its own case.
d=$(fresh_copy)
printf 'The contrast is 2.92:1 on the dark ground.\n' > "$d/CONTRIBUTING.md"
( cd "$d" && git add -A ) >/dev/null 2>&1
if out=$(cd "$d" && ./tools/check-dogfood.sh 2>&1); then
  ok "a count's digits inside a decimal are not an unregistered claim"
else
  bad "check-dogfood read «2.92:1» as a claim about the catalogue"; printf '%s\n' "$out" | sed 's/^/        /'
fi

# The corpus itself moving, with every claim left at the old number.
d=$(fresh_copy)
python3 - "$d/skills/ru-text/references/info-style.md" <<'PY'
import io, re, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
s = re.sub(r'(?m)^(## B\. Каталог стоп-слов.*\n)', r'\1\nвыдуманное|заменённое\n', s, count=1)
io.open(p, 'w', encoding='utf-8').write(s)
PY
expect_dogfood "the corpus growing past its claims is caught" "and these do not" "$d"

# The number of machine-text tells, stated six times across two READMEs and measured nowhere.
# The count is not the number of rules in the file: AD-18 is a rule about human emphasis and
# says so in its own body, so «eighteen rules, seventeen tells» are both true and a reader
# counting headings gets the other number. A handoff note spent a session calling this a
# contradiction. Three mutations: the corpus moving, one claim left behind, and a statement
# nobody registered.
d=$(fresh_copy)
python3 - "$d/skills/ru-text/references/addenda-marks.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = '**Not a neuroslop tell, deliberately.**'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, '**A tell like any other.**'))
PYEOF
expect_dogfood "a rule that stopped excluding itself is counted" "the corpus holds 18" "$d"

d=$(fresh_copy)
python3 - "$d/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = 'Всего таких признаков 17'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, 'Всего таких признаков 16'))
PYEOF
expect_dogfood "one README left behind when the tells move is caught" "the corpus holds 17" "$d"

d=$(fresh_copy)
printf 'Навык знает семнадцать признаков машинного текста.\n' > "$d/CONTRIBUTING.md"
( cd "$d" && git add -A ) >/dev/null 2>&1
expect_dogfood "an unregistered statement of the tell count is caught" "no claim is registered" "$d"

# The minimal pair for the hole a reviewer opened: the SAME sentence, inside a file that is
# on the claim list. The first version skipped claimant files wholesale, so a claim could rot
# inside the very README the checker was reading — the substring test found the phrase
# somewhere in the file and nothing looked at the rest of it. Registered claims are now
# subtracted from the LINE, and the sweep knows every number it can spell, not just today's:
# a site left behind states the OLD count, which the current value's patterns cannot see.
d=$(fresh_copy)
printf '\nВ справочнике шестнадцать признаков машинного текста.\n' >> "$d/README.md"
expect_dogfood "a stale count left inside a claimant README is caught" "no claim is registered" "$d"

# Every claim row, one at a time. Mutating all six at once proves nothing: a checker holding
# one row would still fail. A reviewer showed the list could be cut from six rows to two and
# the fixtures stayed green — four of the six sites were pinned by nothing.
for claim in 'находит 17 признаков ИИ-текста|находит 17 признаков письма машины' \
             'Всего таких признаков 17|Всего таких признаков ровно столько' \
             '17 признаков ИИ-текста с|17 признаков письма машины с' \
             'seventeen tells of machine-written text|seventeen marks of machine-written text' \
             'There are seventeen such tells in all|There are seventeen such items in all' \
             'seventeen tells of machine writing, with|seventeen tells of machine prose, with'; do
  old=${claim%%|*}
  new=${claim#*|}
  d=$(fresh_copy)
  for f in README.md README.en.md; do
    python3 - "$d/$f" "$old" "$new" <<'PYEOF'
import io, sys
p, old, new = sys.argv[1], sys.argv[2], sys.argv[3]
s = io.open(p, encoding='utf-8').read()
if old in s:
    io.open(p, 'w', encoding='utf-8').write(s.replace(old, new, 1))
PYEOF
  done
  expect_dogfood "a tell claim rephrased away is caught: ${old}" "the corpus holds 17" "$d"
done

# Every form the sweep must see, one at a time, in a file no claim list mentions. The pattern
# set could be cut from four to one and the fixtures stayed green.
for form in 'Навык знает семнадцать признаков.' \
            'The skill knows seventeen tells.' \
            'Всего 17 признаков машинного письма.' \
            'It carries 17 tells.'; do
  d=$(fresh_copy)
  printf '%s\n' "$form" > "$d/CONTRIBUTING.md"
  ( cd "$d" && git add -A ) >/dev/null 2>&1
  expect_dogfood "an unregistered count in the form «$form» is caught" "no claim is registered" "$d"
done

# A heading whose dot was forgotten. `## AD-19 Foo` used to be invisible to the parser, so a
# rule added with a typo was silently uncounted — a wrong PASS produced by a slip of the hand.
d=$(fresh_copy)
printf '\n## AD-19 A rule added with the dot forgotten\n\nBody.\n' \
  >> "$d/skills/ru-text/references/addenda.md"
expect_dogfood "an AD heading missing its dot is still counted" "the corpus holds 18" "$d"

# The Notion template's own size, which was stated four times in two languages and measured
# nowhere. One of the four overstated by more than double: «9 признаков в 4 категориях» over
# a section holding four tells and nine examples.
d=$(fresh_copy)
python3 - "$d/notion/ru-text-notion-skill.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = '### Пустой зачин'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, '### Пустой зачин\n\nA fifth tell.\n\n### Ещё один признак'))
PYEOF
expect_dogfood "a tell added to the Notion template its README did not count is caught" "does not say" "$d"

d=$(fresh_copy)
python3 - "$d/notion/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = '- 30 anti-patterns'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, '- 31 anti-patterns'))
PYEOF
expect_dogfood "a Notion count left behind in the English half is caught" "does not say" "$d"

# A claim whose numeral CONTAINS the true one. The collision was found on the word forms —
# «восемнадцать» holds «семнадцать» letter for letter, and a substring test passed a README
# claiming EIGHTEEN over a reference holding seventeen. The Russian sites state the count in
# digits now (§G.1 of editorial-grammar: ten and up are digits), so the case is pinned on the
# digit form, where the same collision lives: «117» contains «17». The word forms `bounded()`
# still knows are what catches a stale claim that arrives spelled out.
d=$(fresh_copy)
python3 - "$d/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = 'Всего таких признаков 17'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, 'Всего таких признаков 117'))
PYEOF
expect_dogfood "a claim whose numeral CONTAINS the true one is caught" "the corpus holds 17" "$d"

# A claim written across a line break. Claims are prose and prose wraps: the roadmap says
# «seventeen tells\nof machine prose», and a checker reading line by line calls it missing.
d=$(fresh_copy)
python3 - "$d/docs/roadmap-v3-grammar.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = 'seventeen tells'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, 'a good number of tells'))
PYEOF
expect_dogfood "a wrapped claim rephrased away is caught" "the corpus holds 17" "$d"

# The rest of the sweep's forms, and the rest of the window. The pattern set was pinned at
# two values out of the eleven it covers, and the «таких» / «such» alternative at none.
for form in 'Навык знает семнадцать таких признаков.' \
            'The skill holds seventeen such tells.' \
            'Раньше их было пятнадцать признаков.' \
            'Двадцать признаков — потолок.' \
            'Навык знает девять признаков ИИ-текста.' \
            'Once there were five tells.'; do
  d=$(fresh_copy)
  printf '%s\n' "$form" > "$d/CONTRIBUTING.md"
  ( cd "$d" && git add -A ) >/dev/null 2>&1
  expect_dogfood "an unregistered count in the form «$form» is caught" "no claim is registered" "$d"
done

# A claim is about the words, not about which codepoint separates them. `notion/README.md`
# states «в 8 категориях», and the typography gate binds that single-letter preposition with
# U+00A0 — so a byte-exact search stopped finding a sentence that had just been made MORE
# correct. Two gates on one line, disagreeing about a space. Both directions, because the
# live file carries the non-breaking one and a case that only reads it proves nothing.
d=$(fresh_copy)
python3 - "$d/notion/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = '- 92 stop-words across'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
# The claim list writes an ordinary space here, so putting a NON-breaking one in the file
# is what a byte-exact reader cannot survive. The first draft did the reverse and left file
# and template byte-identical — a fixture written for the scenario, not for the contract.
io.open(p, 'w', encoding='utf-8').write(
    s.replace(old, '- 92' + chr(0xA0) + 'stop-words across'))
PYEOF
if (cd "$d" && ./tools/check-dogfood.sh >/dev/null 2>&1); then
  ok "a claim separated by an ordinary space is still found"
else
  bad "a claim stops being found when its space changes codepoint"
  (cd "$d" && ./tools/check-dogfood.sh 2>&1) | grep -F FAIL | sed 's/^/        /'
fi

# A claim deleted outright, then reassembled by two unrelated paragraphs standing next to
# each other. The codepoint-agnostic reader collapsed newlines too, so it read the whole file
# as one line and called the claim present — the very failure its sibling matcher documents
# a hundred lines below.
d=$(fresh_copy)
python3 - "$d/notion/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = '- 92 stop-words across 8 categories with replacements'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
# ONLY the catalogue claim is broken. The first draft split the line in a way that destroyed
# the CATEGORY claim too, and `verify_claims` words both failures identically — so the case
# passed on the collateral damage and would have reported success forever while the arm it
# was written for stayed unheld. `across 8 categories` is left contiguous on purpose.
io.open(p, 'w', encoding='utf-8').write(
    s.replace(old, 'Ends in - 92\n\nstop-words across 8 categories with replacements'))
PYEOF
# The needle names the family, not the number: writing today's 92 into it would plant the
# hand-maintained figure this very checker exists to remove.
expect_dogfood "a claim reassembled across a paragraph break is not counted as present" \
  "stop-word catalogue: the corpus says" "$d"


# The blank line as a hard boundary. Flattening the file lets a claim be found across a line
# wrap — and, without this, lets a claim DELETED outright be satisfied by two unrelated
# paragraphs happening to end and begin with the right words.
d=$(fresh_copy)
python3 - "$d/README.en.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = 'There are seventeen such tells in all.'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(
    s.replace(old, 'There are seventeen such\n\ntells in all.'))
PYEOF
expect_dogfood "a claim split by a blank line is not counted as present" "the corpus holds 17" "$d"

# The offset map. Both writing fixtures above are one line long, so nothing proved the sweep
# reports the line a wrapped hit actually sits on rather than the first line of the file.
d=$(fresh_copy)
printf 'Первая строка ни о чём.\n\nВторая строка ни о чём.\n\nЗдесь их семнадцать\nпризнаков.\n' \
  > "$d/CONTRIBUTING.md"
( cd "$d" && git add -A ) >/dev/null 2>&1
out=$(cd "$d" && ./tools/check-dogfood.sh 2>&1) && status=0 || status=$?
if [ "$status" -eq 0 ]; then
  bad "a wrapped unregistered count is not caught at all"
elif printf '%s' "$out" | grep -qF 'CONTRIBUTING.md:5'; then
  ok "a wrapped unregistered count is reported on the line it starts at"
else
  bad "a wrapped unregistered count is reported on the wrong line"
  printf '%s\n' "$out" | grep -F 'CONTRIBUTING.md' | sed 's/^/        /'
fi

# The exemption list names two lines of ordinary prose that put a numeral beside «признак».
# A list of exceptions that is not itself checked becomes a list of lies.
d=$(fresh_copy)
python3 - "$d/skills/ru-text/references/info-style.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = 'Три признака слабого текста'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, 'Признаки слабого текста'))
PYEOF
expect_dogfood "an exemption naming a line that is gone is caught" "drop the exemption" "$d"

# The other direction, and the one that makes an exemption dangerous: a phrase that occurs
# twice silences two lines while the checker only ever needed one silenced. One entry could
# then hide a real stale claim that happened to be worded the same way.
d=$(fresh_copy)
printf '\nТри признака слабого текста: повтор той же формулировки ниже по файлу.\n' \
  >> "$d/skills/ru-text/references/info-style.md"
expect_dogfood "an exemption that silences more than one line is caught" "not a phrase" "$d"

# The skip list and the extension filter, each of which could be widened or narrowed with the
# suite green. One case per boundary, in a file no claim mentions.
d=$(fresh_copy)
printf '\nЗдесь семнадцать признаков.\n' >> "$d/INSTALL.md"
expect_dogfood "an unregistered count in a top-level file outside the skip list is caught" \
  "no claim is registered" "$d"

d=$(fresh_copy)
printf '\n# seventeen tells are described here\n' >> "$d/skills/ru-text/agents/openai.yaml"
expect_dogfood "an unregistered count in a YAML file is caught" "no claim is registered" "$d"

# The index and the size of a reference file (3.0).
d=$(fresh_copy)
perl -i -pe 's{^\| AD-7, AD-8, }{| AD-8, }' "$d/skills/ru-text/references/addenda.md"
expect_dogfood "a rule the index does not lead to is caught" "AD-7: the index sends to nowhere" "$d"

d=$(fresh_copy)
perl -i -pe 's{^\| AD-7, AD-8, }{| AD-7, AD-12, AD-8, }' "$d/skills/ru-text/references/addenda.md"
expect_dogfood "a rule the index leads to twice is caught" "AD-12: the index sends to" "$d"

d=$(fresh_copy)
grep -v '| AD-3 |$' "$d/skills/ru-text/references/addenda.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/references/addenda.md"
expect_dogfood "a rule with no sign in the index is caught" "AD-3: no sign of it" "$d"

d=$(fresh_copy)
grep -v 'AD-13 |' "$d/skills/ru-text/references/addenda.md" | grep -v '^| AD-13 |' > "$d/t" && mv "$d/t" "$d/skills/ru-text/references/addenda.md"
expect_dogfood "a rule that lost both its signs is caught" "AD-13: no sign of it" "$d"

d=$(fresh_copy)
awk '/^## AD-3\./ { print; skip = 1; next } /^## / { skip = 0 } !skip { print }' "$d/skills/ru-text/references/addenda-substance.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/references/addenda-substance.md"
expect_dogfood "a rule reduced to its heading is caught" "AD-3: addenda-substance.md holds its heading" "$d"

d=$(fresh_copy)
awk 'BEGIN { for (i = 0; i < 801; i++) print "" }' >> "$d/skills/ru-text/references/anti-patterns.md"
expect_dogfood "a reference file past 800 lines is caught" "the limit is 40000 and 800" "$d"

d=$(fresh_copy)
awk 'BEGIN { for (i = 0; i < 700; i++) print "Строка, которая нужна только для объёма файла в этом случае." }' >> "$d/skills/ru-text/references/anti-patterns.md"
expect_dogfood "a reference file past 40000 bytes is caught" "the limit is 40000 and 800" "$d"

# Past twenty the checker refuses instead of demanding «двадцать один признаков», which is
# ungrammatical — in the repository whose subject is grammar.
d=$(fresh_copy)
python3 - "$d/skills/ru-text/references/addenda.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
s += ''.join('\n## AD-%d. Filler\n\nBody.\n' % k for k in range(20, 24))
io.open(p, 'w', encoding='utf-8').write(s)
PYEOF
expect_dogfood "a count past the word table is refused, not guessed" "knows no word form" "$d"

# Outside a git checkout the sweep cannot run, and must say so rather than emit a traceback.
d=$(fresh_copy)
mv "$d/.git" "$d/.git-disabled"
expect_dogfood "a copy that is not a git checkout is named, not crashed on" "not a git checkout" "$d"

# --print is advertised as «what it measured, and every place that claims it», and no case
# ever ran it. A branch nobody executes is a branch nobody maintains.
d=$(fresh_copy)
out=$(cd "$d" && ./tools/check-dogfood.sh --print 2>&1) && status=0 || status=$?
if [ "$status" -ne 0 ]; then
  bad "--print exits non-zero"
elif printf '%s' "$out" | grep -qF 'machine-text tells: 17' \
  && printf '%s' "$out" | grep -qF 'seventeen tells of machine writing'; then
  ok "--print lists the tell count and every place that states it"
else
  bad "--print does not list the tell claims it advertises"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

# The Notion gate measures four numbers, and three of them could be replaced by the constant
# they were measuring with the suite green. One case per number: change the TEMPLATE and the
# README's figure must stop matching — which a constant cannot notice.
d=$(fresh_copy)
python3 - "$d/notion/ru-text-notion-skill.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = '| Ruble symbol after number | 1500 руб | 1 500 ₽ |'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(
    s.replace(old, old + '\n| Degree sign | 20 C | 20 °C |'))
PYEOF
expect_dogfood "a typography row the Notion README did not count is caught" "does not say" "$d"

d=$(fresh_copy)
python3 - "$d/notion/ru-text-notion-skill.md" <<'PYEOF'
import io, re, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
head = '### Плеоназмы (убрать лишнее слово)'
assert s.count(head) == 1, 'anchor moved; fix the fixture'
i = s.index(head)
j = s.index('\n\n', s.index('|---', i))
io.open(p, 'w', encoding='utf-8').write(s[:j] + '\n| совместное сотрудничество | сотрудничество |' + s[j:])
PYEOF
expect_dogfood "an anti-pattern row the Notion README did not count is caught" "does not say" "$d"

d=$(fresh_copy)
python3 - "$d/notion/ru-text-notion-skill.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = '| Объясню чётко, по делу. | Объясню. |'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(
    s.replace(old, old + '\n| Скажу коротко и ясно. | Скажу. |'))
PYEOF
expect_dogfood "a tell example the Notion README did not count is caught" "does not say" "$d"

# The template's own heading is a consumer too: «Top 30» over thirty-one rows is the same
# defect one level in, and it sits inside the file the gate measures.
d=$(fresh_copy)
python3 - "$d/notion/ru-text-notion-skill.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = '## Anti-Patterns: Top 30'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, '## Anti-Patterns: Top 29'))
PYEOF
expect_dogfood "a template heading that miscounts its own section is caught" "does not head its section" "$d"

# The size of a full check moves with every rule, and the READMEs state it.
d=$(fresh_copy)
printf '%09000d' 0 >> "$d/skills/ru-text/references/typography.md"
expect_dogfood "a full check that has grown past what the README says is caught" "says the full check reads" "$d"

# The Russian half of the Notion README was held by nothing: «сверяет с обеими половинами»
# was true of the code and false of the cases.
d=$(fresh_copy)
python3 - "$d/notion/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
import re
m = re.findall(r'^- (\d+) правил типографики', s, re.M)
assert len(m) == 1, 'anchor moved; fix the fixture'
old = '- %s правил типографики' % m[0]
io.open(p, 'w', encoding='utf-8').write(s.replace(old, '- %d правил типографики' % (int(m[0]) + 1)))
PYEOF
expect_dogfood "a Notion count left behind in the Russian half is caught" "does not say" "$d"

# The Notion gate's own reader, both directions. It was left byte-exact when its sibling
# stopped being so — two readers of one file disagreeing about what a space is — and then
# both had to learn that a newline is NOT one.
d=$(fresh_copy)
python3 - "$d/notion/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = '- 30 anti-patterns'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, '- 30' + chr(0xA0) + 'anti-patterns'))
PYEOF
if (cd "$d" && ./tools/check-dogfood.sh >/dev/null 2>&1); then
  ok "a Notion claim separated by a non-breaking space is still found"
else
  bad "the Notion reader still compares spaces by codepoint"
  (cd "$d" && ./tools/check-dogfood.sh 2>&1) | grep -F FAIL | sed 's/^/        /'
fi

d=$(fresh_copy)
python3 - "$d/notion/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
import re
m = re.findall(r'^- (\d+) typography rules \(applied every time the skill runs\)', s, re.M)
assert len(m) == 1, 'anchor moved; fix the fixture'
old = '- %s typography rules (applied every time the skill runs)' % m[0]
io.open(p, 'w', encoding='utf-8').write(
    s.replace(old, '- %s\n\ntypography rules (applied every time the skill runs)' % m[0]))
PYEOF
expect_dogfood "a Notion claim reassembled across a paragraph break is not counted as present" \
  "does not say" "$d"

printf 'selftest: build-release.sh\n'

expect_build() { # $1=case-name $2=needle $3=dir [$4=mode: check|build]
  # NOT `${4:---check}`: that substitutes the default for an EMPTY fourth argument too, so
  # the «dirty tree» case silently ran in --check mode and passed. A named mode cannot do
  # that, and the mistake is invisible in the output when it happens.
  name=$1; needle=$2; d=$3
  if [ "${4:-check}" = "build" ]; then flag=""; else flag="--check"; fi
  out=$(cd "$d" && ./tools/build-release.sh $flag 2>&1) && status=0 || status=$?
  if [ "$status" -eq 0 ]; then
    bad "$name — build-release PASSED on corrupted input"
  elif printf '%s' "$out" | grep -qF "$needle"; then
    ok "$name"
  else
    bad "$name — failed, but not for the stated reason (wanted: $needle)"
    printf '%s\n' "$out" | tail -3 | sed 's/^/        /'
  fi
}

d=$(fresh_copy)
if (cd "$d" && ./tools/build-release.sh --check >/dev/null 2>&1); then
  ok "an untouched copy builds both assets and round-trips"
else
  bad "an untouched copy FAILS build-release — the cases below mean nothing"
  (cd "$d" && ./tools/build-release.sh --check 2>&1) | tail -4 | sed 's/^/        /'
fi

# A reference file dropped from the index. This is the failure with no symptom: the skill
# still installs, still activates, and answers from whatever corpus it has left.
d=$(fresh_copy)
( cd "$d" && git rm -q --cached skills/ru-text/references/ux-writing.md ) >/dev/null 2>&1
expect_build "a reference file missing from the asset is caught" "in the asset" "$d"

# The build must not run at all without the skill it is named after.
d=$(fresh_copy)
( cd "$d" && git rm -q --cached skills/ru-text/SKILL.md ) >/dev/null 2>&1
expect_build "a staged tree with no ru-text/SKILL.md is caught" "no ru-text/SKILL.md" "$d"

# Without --check the tree must be clean: an artefact built from a dirty tree matches no
# commit, and the version inside it is then a claim about code that does not exist.
d=$(fresh_copy)
printf 'scratch\n' > "$d/skills/ru-text/references/scratch.md"
expect_build "a dirty tree refuses a real build" "working tree is dirty" "$d" build

# --check is a gate, and a gate takes nothing away: it used to delete the assets of a real build.
d=$(fresh_copy); mkdir "$d/dist"; printf 'an asset\n' > "$d/dist/ru-text-skill.zip"
if (cd "$d" && ./tools/build-release.sh --check >/dev/null 2>&1) && [ "$(cat "$d/dist/ru-text-skill.zip" 2>/dev/null)" = 'an asset' ]; then
  ok "--check leaves the dist/ of a real build as it is"
else
  bad "--check took away the dist/ of a real build, or did not pass"
fi

printf 'selftest: gates.sh\n'

# gates.sh remembers a green run (tools/gates-record.py). The records of this suite lie in a folder of this
# run: the real ones are neither read, nor written, nor taken back here.
export GATES_RECORDS="$TMPROOT/records"

# gates.sh calls this file, so a case that ran it unmodified would re-enter the selftest
# forever. The copy's selftest is replaced by a stub whose exit code the case chooses:
# what is under test here is the ORCHESTRATION — that a red checker stops the run, that a
# green tree does not — never the checker being stubbed.
# The stub prints a summary line as well as choosing an exit code, because gates.sh now
# requires one: a run that printed no summary did not finish, whatever it exited with.
stub_selftest() {
  printf '#!/bin/sh\nprintf "selftest: 1 passed, %s failed\\n"\nexit %s\n' "$2" "$2" \
    > "$1/tools/selftest.sh"
  chmod +x "$1/tools/selftest.sh"
}

d=$(fresh_copy); stub_selftest "$d" 0
if "$d/tools/gates.sh" >/dev/null 2>&1; then
  ok "gates.sh passes on an untouched copy"
else
  bad "gates.sh FAILS on an untouched copy — every case below means nothing"
  "$d/tools/gates.sh" 2>&1 | sed 's/^/        /'
fi

d=$(fresh_copy); stub_selftest "$d" 1
if "$d/tools/gates.sh" >/dev/null 2>&1; then
  bad "gates.sh passed although a checker exited non-zero"
else
  ok "a red checker stops gates.sh"
fi

# A suite that DIED mid-run: status 0, no summary. Not hypothetical — an uninitialised
# counter aborted this very file under `set -eu`, and its EXIT trap turned the abort into
# a zero. gates.sh read it as a pass, and every gate below it ran on a lie.
d=$(fresh_copy)
printf '#!/bin/sh\nprintf "  ok    one case\\n"\nexit 0\n' > "$d/tools/selftest.sh"
chmod +x "$d/tools/selftest.sh"
if "$d/tools/gates.sh" >/dev/null 2>&1; then
  bad "gates.sh passed although the selftest exited 0 without finishing"
else
  ok "a selftest that exits 0 without a summary stops gates.sh"
fi

# The no-loss gate is the LAST step, so a script that quietly stopped earlier would still
# pass the case above. Losing a corpus line must reach it.
#
# The line is taken from typography.md, which has not changed since v1.10.1, and NOT from
# addenda.md. The gate compares against the pinned baseline, so it can only miss an atom
# the baseline HAS: trimming a line added after v1.10.1 is invisible to it by design, and
# this case silently stopped testing anything the day addenda.md grew a new last line.
#
# A named rule, not `sed '$d'`. The last LINE of a reference file is not necessarily the
# last ATOM of it — typography.md ends on blank lines, so deleting the last line deleted
# nothing the gate could miss, and the case passed the corpus as intact while asserting the
# opposite. R1 is the first typography rule and has been in the corpus since long before
# the pinned baseline.
d=$(fresh_copy); stub_selftest "$d" 0
sed '/^R1\. Основные кавычки/d' "$d/skills/ru-text/references/typography.md" > "$d/trimmed" \
  && mv "$d/trimmed" "$d/skills/ru-text/references/typography.md"
grep -q '^R1\. Основные кавычки' "$d/skills/ru-text/references/typography.md" \
  && bad "the fixture did not remove R1 — the case below proves nothing"
if "$d/tools/gates.sh" >/dev/null 2>&1; then
  bad "gates.sh passed on a corpus that lost a line — it never reached the no-loss gate"
else
  ok "a corpus that lost a line stops gates.sh"
fi

# gates.sh and the CI workflow are two copies of one sequence, kept in step by hand. Two
# copies drift; this is the case that says so out loud. Comments are stripped first, so
# naming a checker in prose does not count as running it.
CI=$ROOT/.github/workflows/gates.yml
# The character class covers what a checker may actually be named. It was `[a-z0-9-]+`,
# which cannot see `tools/check_new.sh`, `tools/checkNew.sh`, or anything in a subdirectory
# — three ways to add a checker to one file and not the other with this case still green.
checkers() { sed 's/#.*//' "$1" | grep -oE 'tools/[A-Za-z0-9._/-]+\.sh' | sort -u; }
if [ ! -f "$CI" ]; then
  bad "the CI workflow is missing — gates.sh has nothing to be in step with"
elif [ "$(checkers "$ROOT/tools/gates.sh")" = "$(checkers "$CI")" ]; then
  ok "gates.sh invokes exactly the checkers CI invokes"
else
  bad "gates.sh and CI disagree about which checkers run"
  printf '        gates.sh: %s\n' "$(checkers "$ROOT/tools/gates.sh" | tr '\n' ' ')"
  printf '        CI:       %s\n' "$(checkers "$CI" | tr '\n' ' ')"
fi

# Naming a checker is not running it. A checker whose failure is swallowed — `|| true`,
# or the line replaced by an `echo` that still mentions it — leaves the case above green,
# because that case compares NAMES. This one compares the shape of the invocation: every
# line in gates.sh that runs a checker must hand its failure to `fail`, and there must be
# as many such lines as there are checkers, so that deleting one is not a way to pass.
# `if ! tools/x.sh; then :; fi` runs a checker too, and the anchor used to miss it — a
# swallowed failure in that shape was invisible to both arms of this case.
guarded_invocations() { sed 's/#.*//' "$1" | grep -E '^[[:space:]]*(if[[:space:]]+!?[[:space:]]*)?tools/[A-Za-z0-9._/-]+\.sh' || true; }
inv=$(guarded_invocations "$ROOT/tools/gates.sh")
inv_n=$(printf '%s\n' "$inv" | grep -c . || true)
unguarded=$(printf '%s\n' "$inv" | grep -c -v '|| fail' || true)
[ -z "$inv" ] && inv_n=0 && unguarded=0
if [ "$inv_n" -ge 4 ] && [ "$unguarded" -eq 0 ]; then
  ok "every checker gates.sh runs hands its failure to fail (${inv_n} invocations)"
else
  bad "gates.sh: ${inv_n} checker invocations, ${unguarded} of them unguarded (want >=4 and 0)"
  printf '%s\n' "$inv" | sed 's/^/        /'
fi

# The executable-and-parseable gate is the one step of gates.sh no name comparison can see:
# it is written as the glob `tools/*.sh`, which matches no checker path. It was removable
# with every case still green. Tested by behaviour rather than by grep — a checker that
# cannot be parsed, in a subdirectory, must stop the run.
d=$(fresh_copy); stub_selftest "$d" 0
mkdir -p "$d/tools/sub"
printf '#!/bin/sh\nif then fi\n' > "$d/tools/sub/broken.sh"; chmod +x "$d/tools/sub/broken.sh"
out=$("$d/tools/gates.sh" 2>&1) && st=0 || st=$?
if [ "$st" -eq 0 ]; then
  bad "an unparseable checker did not stop gates.sh — the syntax gate is gone or shallow"
elif printf '%s' "$out" | grep -qF 'syntax error: tools/sub/broken.sh'; then
  ok "an unparseable checker in a subdirectory stops gates.sh, and says which one"
else
  bad "gates.sh failed, but not on the syntax gate — the case proves nothing"
  printf '%s\n' "$out" | tail -3 | sed 's/^/        /'
fi

# The syntax gate must speak the runner's shell. /bin/sh is bash 3.2 on macOS and dash on
# the ubuntu runner, so a bashism passed locally and failed in CI — the divergence a local
# gate exists to catch first. Skipped, loudly, where dash is absent: a case that cannot run
# must not report as a case that passed.
if command -v dash >/dev/null 2>&1; then
  d=$(fresh_copy); stub_selftest "$d" 0
  printf '#!/bin/sh\narr=(a b)\necho "$arr"\n' > "$d/tools/bashism.sh"; chmod +x "$d/tools/bashism.sh"
  if "$d/tools/gates.sh" >/dev/null 2>&1; then
    bad "a bashism in a checker passed the syntax gate — sh -n instead of dash -n?"
  else
    ok "a bashism in a checker is caught locally, as it would be on the runner"
  fi
else
  note "dash absent — the bashism case did not run (the runner's /bin/sh is dash)"
fi

# Static, and said to be static: $ROOT must reach python through argv, never spliced into
# the source. A repository checked out into a directory whose name contains an apostrophe
# closes the string literal and runs what follows; the milder half is a false «the corpus
# is no longer NFC» about a file that is fine.
spliced=$(grep -cE "glob\.glob\('\\\$ROOT|open\('\\\$ROOT|'\\\$ROOT/" "$ROOT/tools/selftest.sh" || true)
viaargv=$(grep -cE "^(elif )?python3 - \"\\\$ROOT\"|^ *folded=\\\$\(python3 - \"\\\$ROOT\"" "$ROOT/tools/selftest.sh" || true)
if [ "$spliced" -eq 0 ] && [ "$viaargv" -ge 2 ]; then
  ok "both python blocks take \$ROOT through argv, none splices it into the source"
else
  bad "\$ROOT spliced into python source (${spliced} sites) or argv form lost (${viaargv} of 2)"
fi

# The parity case compares two sets built by ONE regex, so narrowing that regex blinds both
# sides at once and the case cannot notice. Pin its breadth directly, on the names that
# broke it: an underscore, a camel hump, a subdirectory.
probe=$(printf 'tools/check_new.sh\ntools/checkNew.sh\ntools/sub/deep.sh\n' \
        | grep -cE 'tools/[A-Za-z0-9._/-]+\.sh' || true)
[ "$probe" -eq 3 ] && ok "the checker-name pattern covers _, camelCase and subdirectories" \
                   || bad "the checker-name pattern matched $probe of 3 — divergence would go unseen"

# CI can stop RUNNING a checker while still naming it, and the name comparison would stay
# green. Every checker named in the workflow must sit on a line that runs it.
if [ -f "$CI" ]; then
  badline=$(sed 's/#.*//' "$CI" | grep -E 'tools/[A-Za-z0-9._/-]+\.sh' \
            | grep -vE '^[[:space:]]*(run:[[:space:]]*)?(\$\()?(sha256sum|for|\[|tools/)' | grep -c . || true)
  [ "$badline" -eq 0 ] && ok "every checker the CI workflow names is on a line that runs it" \
                       || bad "CI names $badline checker(s) outside a running line"
fi

# The baseline pin is written out twice for the same reason, and a stale copy is worse
# than none: the local gate would keep vouching for a baseline the repository no longer has.
#
# Comments are stripped from BOTH sides. Stripping only the local one meant a CI pin block
# commented out — the check gone, the text still there — compared equal and stayed green.
if [ -f "$CI" ]; then
  hashes() { sed 's/#.*//' "$1" | grep -oE '[0-9a-f]{64}' | sort -u; }
  pinpath() { sed 's/#.*//' "$1" | grep -oE 'tools/baseline/[A-Za-z0-9.-]+' | sort -u; }
  pin_local=$(hashes "$ROOT/tools/gates.sh"); pin_ci=$(hashes "$CI")
  path_local=$(pinpath "$ROOT/tools/gates.sh"); path_ci=$(pinpath "$CI")
  if [ -n "$pin_local" ] && [ -n "$path_local" ] &&
     [ "$pin_local" = "$pin_ci" ] && [ "$path_local" = "$path_ci" ]; then
    ok "the baseline pin in gates.sh matches CI, file and hash"
  else
    bad "baseline pin differs: gates.sh $path_local $pin_local / CI $path_ci $pin_ci"
  fi
fi

# ── a folder that has passed is not run again ─────────────────────────────────
# Every case is a way for that promise to go wrong.
gates_of() { # gates_of <folder> [NAME=value ...] — $out is what its gates said, $st is their code
  gd=$1; shift
  out=$(env -u CI -u GATES_FULL "$@" "$gd/tools/gates.sh" 2>&1) && st=0 || st=$?
}
committed() { # committed <folder> — only a folder with everything committed has a state
  git -C "$1" add -A && git -C "$1" -c user.name=selftest -c user.email=selftest@example.org -c commit.gpgsign=false commit -qm copy
}
record_of() { # record_of <folder> <arguments of gates-record.py>
  gd=$1; shift
  env -u CI python3 -I "$gd/tools/gates-record.py" "$@"
}
stood() { # stood <case> — the gates believed the record and ran nothing
  if [ "$st" -eq 0 ] && printf '%s' "$out" | grep -qE '^gates: NOT RUN — .* [0-9:]{5} ' && ! printf '%s' "$out" | grep -qE '^(selftest:|gates: ok)'; then
    ok "$1"
  else
    bad "$1 — the gates went, or did not say that they stood"
    printf '%s\n' "$out" | tail -5 | sed 's/^/        /'
  fi
}
went() { # went <case> [needle] — the gates ran, and were red for the reason that is in the tree
  if [ "$st" -ne 0 ] && printf '%s' "$out" | grep -qF "${2:-gates: FAIL — selftest}"; then
    ok "$1"
  else
    bad "$1 — a record hid a red tree, or it was red for another reason (wanted: ${2:-gates: FAIL — selftest})"
    printf '%s\n' "$out" | tail -5 | sed 's/^/        /'
  fi
}

d=$(fresh_copy); stub_selftest "$d" 0; printf 'stray/\n' > "$d/.gitignore"; committed "$d"
git init -q "$TMPROOT/caller"      # its git hook calls the gates, and gives them its GIT_DIR
gates_of "$d" GIT_DIR="$TMPROOT/caller/.git"
if [ "$st" -eq 0 ] && printf '%s' "$out" | grep -qx 'gates: PASS'; then ok "a committed copy passes, and is run"; else bad "a committed copy FAILS — the cases of the record mean nothing"; printf '%s\n' "$out" | tail -5 | sed 's/^/        /'; fi
if [ -z "$(git -C "$TMPROOT/caller" for-each-ref)$(git -C "$TMPROOT/caller" ls-files)" ]; then
  ok "the gates leave alone the repository whose git hook calls them"
else
  bad "a selftest made its commits in the repository whose git hook called the gates"
fi
gates_of "$d"; stood "a folder that has passed is not run again, and the gates say when it passed"
# 25.12.2026: the same commit was green in one folder and red in another, where a manifest that git ignores
# named a picture that was not there.
mkdir -p "$d/stray/.claude-plugin"; printf '{"icon": "./assets/absent.png"}\n' > "$d/stray/.claude-plugin/plugin.json"
gates_of "$d"; went "a stray manifest that git ignores is seen by the gates, though the commit has passed" "missing file: stray/.claude-plugin/plugin.json.icon -> ./assets/absent.png"

# From here on the tree is red: its selftest fails. When it is told to, it first waits, or leaves a record of
# this folder, as another run of the same folder would.
d=$(fresh_copy); printf 'stray/\n.claude/worktrees/\n' > "$d/.gitignore"; mkdir "$d/.claude/worktrees"
cat > "$d/tools/selftest.sh" <<'STUB'
#!/bin/sh
if [ -n "${WAIT:-}" ]; then : > "$WAIT"; i=0; while [ ! -e "$WAIT.over" ] && [ "$i" -lt 300 ]; do sleep 0.1; i=$((i + 1)); done; fi
if [ -n "${ANOTHER:-}" ]; then cp "$ANOTHER" "$ANOTHER_TO"; fi
echo 'selftest: 1 passed, 1 failed'
exit 1
STUB
committed "$d"
gates_of "$d" GATES_RECORDS="$TMPROOT/records-red"
if [ "$st" -ne 0 ] && [ ! -e "$TMPROOT/records-red" ]; then ok "a red run leaves no record"; else bad "a red run left a record, or was not red"; fi

# A record says of the red tree that it has passed, so the code of the gates tells whether they ran. A red run
# takes the record back, so every case is given it anew. What a case has changed is undone after it.
GATES_RECORDS=$TMPROOT/records-of-a-red-tree
vouch() { # a record of $d as it lies; $f is its file, $w is the state
  w=$(record_of "$d" state); record_of "$d" write "$w" 'selftest: 1 passed, 0 failed'
  f=$(ls "$GATES_RECORDS"/*); cp "$f" "$TMPROOT/record"
}
given() { cp "$TMPROOT/record" "$f"; gates_of "$d" "$@"; }
vouch
given; stood "a record is believed while nothing has changed"
printf 'x\n' >> "$d/README.md"
given; went "a changed file: the gates run"
git -C "$d" checkout -q -- README.md
git -C "$d" update-index --force-remove SUPPORT.md
given; went "a file out of the index: the gates run"
git -C "$d" add SUPPORT.md
git -C "$d" update-index --assume-unchanged README.md
given; went "a file hidden from git status: the gates run"
git -C "$d" update-index --no-assume-unchanged README.md
printf 'x\n' > "$d/new.txt"
given; went "a new file that git does not track: the gates run"
mv "$d/new.txt" "$TMPROOT/new.txt"
mkdir "$d/stray"; printf '{}\n' > "$d/stray/x.json"
given; went "a new file that git ignores: the gates run"
mv "$d/stray" "$TMPROOT/stray"
mkdir "$d/tools/golden/99-empty"
given; went "a new empty folder, which git never names: the gates run"
rmdir "$d/tools/golden/99-empty"
printf 'README.md binary\n' > "$d/.git/info/attributes"
given; went "an attribute in .git/info, which can hide a file from check-private.sh: the gates run"
mv "$d/.git/info/attributes" "$TMPROOT/attributes"
task=$d/.claude/worktrees/task
git init -q "$task"; printf '{}\n' > "$task/x.json"
given; stood "another checkout under .claude/ is not looked into: the record is still believed"
mv "$task/.git" "$TMPROOT/task.git"; printf 'gitdir: elsewhere\n' > "$task/.git"
given; went "a folder under .claude/ whose .git leads nowhere is no checkout to git: the gates run"
mv "$task/.git" "$TMPROOT/task.nowhere"
given; went "a folder under .claude/ without a .git: the gates run"
mv "$task" "$TMPROOT/task"
given GATES_FULL=1; went "GATES_FULL=1: the gates run"
gates_of "$d"; went "a red run takes back the record of a green one: the next one runs too"
given GATES_FULL=0; went "any other word in GATES_FULL: the gates run"
given GATES_FULL=1 ANOTHER="$TMPROOT/record" ANOTHER_TO="$f"
gates_of "$d"; went "a red run takes back the record that another run left while it was at work"
cp "$TMPROOT/record" "$f"; out=$(env -u GATES_FULL CI=true "$d/tools/gates.sh" 2>&1) && st=0 || st=$?
went "in CI: the gates run"
for s in TERM:130 KILL:137; do
  cp "$TMPROOT/record" "$f"; wait_at=$TMPROOT/wait-${s%:*}
  env -u CI GATES_FULL=1 WAIT="$wait_at" TMPDIR="$TMPROOT" "$d/tools/gates.sh" >/dev/null 2>&1 &
  i=0; while [ ! -e "$wait_at" ] && [ "$i" -lt 300 ]; do sleep 0.1; i=$((i + 1)); done
  kill -"${s%:*}" $!; : > "$wait_at.over"; { wait $! && st=0 || st=$?; } 2>/dev/null
  if [ -e "$wait_at" ] && [ "$st" -eq "${s#*:}" ] && [ ! -e "$f" ]; then
    ok "a run that is stopped by ${s%:*} takes back the record of a green one"
  else
    bad "a run stopped by ${s%:*} ended with $st (wanted: ${s#*:}), or left a record behind it"
  fi
done

# the record itself
aged() { # aged <seconds> — the good record, older by so much
  python3 -I -c '
import re, sys
text = open(sys.argv[1], encoding="ascii").read()
print(re.sub(r"(?<= passed at )\d+", lambda m: str(int(m[0]) - int(sys.argv[2])), text), end="")' "$TMPROOT/record" "$1" > "$f"
}
aged $((6 * 86400)); gates_of "$d"; stood "a record six days old is believed"
aged $((7 * 86400 + 1)); gates_of "$d"; went "a record older than seven days: the gates run"
aged -3600; gates_of "$d"; went "a record from the future: the gates run"
head -c 100 "$TMPROOT/record" > "$f"; gates_of "$d"; went "a torn record: the gates run"
printf 'gates: PASS\n' > "$f"; gates_of "$d"; went "a record of another shape: the gates run"
given; stood "after all of that the good record is still believed"
mv "$d" "$TMPROOT/elsewhere"
gates_of "$TMPROOT/elsewhere"; went "the same files in another folder: the gates run"
mv "$TMPROOT/elsewhere" "$d"

# The programs, and what else lies outside the folder. A stand-in is the real program in everything but its
# version, which it can be told. MOCK-JUSTIFY: a second macOS, python3, git or claude is not at hand.
told=$TMPROOT/told; home=$TMPROOT/home; mkdir "$told" "$home"
for t in sw_vers python3 git claude dash; do
  { printf '%s\n' '#!/bin/sh' 'case "${1:---version}" in --version|-VV) [ ! -f "$0.says" ] || exec cat "$0.says" ;; esac'
    printf 'exec "%s" "$@"\n' "$(command -v "$t" || command -v true)"; } > "$told/$t"
  chmod +x "$told/$t"
done
printf '[core]\n\tattributesFile = ~/attributes\n' > "$home/.gitconfig"; mkdir -p "$home/xdg/git"
there() { given PATH="$told:$PATH" HOME="$home" XDG_CONFIG_HOME="$home/xdg" "$@"; }
printf 'hidden.txt\n' >> "$d/.git/info/exclude"; printf 'x\n' > "$d/hidden.txt"
( PATH="$told:$PATH"; HOME=$home; XDG_CONFIG_HOME=$home/xdg; export HOME XDG_CONFIG_HOME; vouch )
there; stood "a record is believed while every program is what it was"
for t in sw_vers python3 git claude; do
  printf '%s 99.0\n' "$t" > "$told/$t.says"
  there; went "another version of $t: the gates run"
  mv "$told/$t.says" "$told/$t.said"
done
cp -p "$told/dash" "$told/dash.was"; printf '# another build\n' >> "$told/dash"
there; went "another dash: the gates run"
mv "$told/dash.was" "$told/dash"
chmod +x "$d/hidden.txt"
there; went "another mode of a file that git does not track: the gates run"
chmod -x "$d/hidden.txt"
cp "$d/.git/info/exclude" "$TMPROOT/exclude"; : > "$d/.git/info/exclude"
there; went "a file that git ignored and now sees, by a rule outside the folder: the gates run"
cp "$TMPROOT/exclude" "$d/.git/info/exclude"
printf 'README.md binary\n' > "$home/attributes"
there; went "an attribute in the core.attributesFile of the user: the gates run"
mv "$home/attributes" "$home/attributes.was"; printf '*.avif\n' > "$home/xdg/git/ignore"
there; went "a line in the ignore file of the user, which the copies obey: the gates run"
mv "$home/xdg/git/ignore" "$home/ignore"; cp "$home/.gitconfig" "$home/gitconfig.was"; printf '\texcludesFile = ~/ignore\n' >> "$home/.gitconfig"
there; went "the same line by core.excludesFile: the gates run"
mv "$home/gitconfig.was" "$home/.gitconfig"
there GIT_ATTR_NOSYSTEM=1; went "the attributes of the system no longer read: the gates run"
there; stood "with the programs and the rules as they were the record is believed again"
browser=$home/Library/Caches/ms-playwright/chromium_headless_shell-0/chrome-headless-shell-x
mkdir -p "$browser"; printf '#!/bin/sh\n' > "$browser/chrome-headless-shell"; chmod +x "$browser/chrome-headless-shell"
there; went "another browser for build-og.sh: the gates run"

# The commit. The bytes on the disk are the same before and after the first of the two, and git status is clean.
mkdir "$d/stray"; printf 'x\n' > "$d/stray/notes.md"; vouch
given; stood "a record of the folder as it is now is believed"
git -C "$d" add -f stray/notes.md; committed "$d"
given; went "a file that git ignored, committed by force: the gates run"
vouch; printf 'x\n' >> "$d/README.md"; committed "$d"
given; went "another commit: the gates run"

# The script on its own: the changes it names, the doubts it has, the runs it does not remember.
was=$(record_of "$d" state --print); printf 'x\n' > "$d/new.txt"; now=$(record_of "$d" state --print)
if printf '%s\n' "$now" | grep -qx "untracked 'new.txt'" && [ "$(printf '%s\n%s\n' "$was" "$now" | sort | uniq -u | grep -c new.txt)" -eq 2 ]; then
  ok "state --print names the file that has changed the state"
else
  bad "state --print does not name the file that has changed the state"
fi
mv "$d/new.txt" "$TMPROOT/new.txt"
refused() { # refused <case> <what the script must say> — $out and $st are of a call that had to be refused
  if [ "$st" -ne 0 ] && [ ! -e "$TMPROOT/records-none" ] && printf '%s' "$out" | grep -qF "$2"; then ok "$1"; return 0; fi
  bad "$1 — it was not refused, or for another reason (wanted: $2)"; printf '%s\n' "$out" | tail -3 | sed 's/^/        /'
  [ ! -e "$TMPROOT/records-none" ] || mv "$TMPROOT/records-none" "$TMPROOT/records-none.$fail"   # the next case does not answer for it
}
asked() { out=$(record_of "$d" state 2>&1) && st=0 || st=$?; }
printf 'x\n' >> "$d/README.md"
asked; refused "a changed file is a doubt, and not a state of its own" "a tracked file is changed or staged"
git -C "$d" checkout -q -- README.md
ln -s "$TMPROOT/new.txt" "$d/stray/link"
asked; refused "a link that leads out of the folder is a doubt" "that was not read here"
mv "$d/stray/link" "$TMPROOT/link"; git init -q "$task"; printf '{}\n' > "$task/x.json"; ln -s ../.claude/worktrees/task/x.json "$d/stray/x.json"
asked; refused "a link into another checkout under .claude/ is a doubt" "that was not read here"
mv "$d/stray/x.json" "$TMPROOT/x.json"; mv "$task" "$TMPROOT/task.again"; mkfifo "$d/pipe"
asked; refused "something that is neither a file nor a folder is a doubt, and is not opened" "pipe is neither a file"
mv "$d/pipe" "$TMPROOT/pipe"; printf '#!/bin/sh\nexit 1\n' > "$told/git"
out=$(PATH="$told:$PATH" record_of "$d" state 2>&1) && st=0 || st=$?; refused "a program that does not answer is a doubt" "no answer from git"

begin() { w=$(record_of "$d" state); }   # a run begins; what follows happens while it is at work
end_of_run() { out=$(GATES_RECORDS="$TMPROOT/${2:-records-none}" record_of "$d" write "$w" "${1:-selftest: 9 passed, 0 failed}" 2>&1) && st=0 || st=$?; }
begin; end_of_run 'selftest: 9 passed, 0 failed, 1 skipped'; refused "a run that skipped a case is not remembered" "only a run with every case passed"
out=$(CI=true GATES_RECORDS="$TMPROOT/records-none" python3 -I "$d/tools/gates-record.py" write "$w" 'selftest: 9 passed, 0 failed' 2>&1) && st=0 || st=$?
refused "nothing is remembered in CI" "this is CI"
begin; cp "$d/LICENSE" "$TMPROOT/license"; printf 'x\n' >> "$d/LICENSE"; cp "$TMPROOT/license" "$d/LICENSE"
end_of_run; refused "a run during which a file was written and put back is not remembered" "LICENSE was written"
begin; : > "$d/docs/x"; mv "$d/docs/x" "$TMPROOT/x"
end_of_run; refused "a run during which a file came and went is not remembered" "docs was written, or something came or went in it"
begin; mv "$d/tools/testdata" "$TMPROOT/testdata"; mv "$TMPROOT/testdata" "$d/tools/testdata"
end_of_run; refused "a run during which a folder went and came back is not remembered" "tools was written, or something came or went in it"
begin; : > "$d/x"; mv "$d/x" "$TMPROOT/x"
end_of_run; refused "a run during which a file came and went in the top folder is not remembered" "the top folder was written, or something came or went in it"
begin; git -C "$d" update-index --force-remove SUPPORT.md; git -C "$d" add SUPPORT.md
end_of_run; refused "a run during which a file left the index and came back is not remembered" "git's index was written"
h=$(git -C "$d" rev-parse HEAD); begin; git -C "$d" update-ref HEAD "$h~1"; git -C "$d" update-ref HEAD "$h"
end_of_run; refused "a run during which HEAD moved and came back is not remembered" "git's HEAD was written"
begin; printf 'README.md binary\n' > "$d/.git/info/attributes"; mv "$d/.git/info/attributes" "$TMPROOT/attributes"
end_of_run; refused "a run during which an attribute came and went in .git/info is not remembered" "git's info was written"
begin; cp "$d/.git/info/exclude" "$TMPROOT/exclude"; printf '*.md\n' >> "$d/.git/info/exclude"; cp "$TMPROOT/exclude" "$d/.git/info/exclude"
end_of_run; refused "a run during which an ignore rule was changed and put back is not remembered" "git's exclude was written"
begin; : > "$d/assets/og/.probe.html"; mv "$d/assets/og/.probe.html" "$TMPROOT/probe"
end_of_run '' records-og; if [ "$st" -eq 0 ]; then ok "what build-og.sh writes for itself in assets/og is no change"; else bad "what build-og.sh writes for itself keeps every run from being remembered"; printf '%s\n' "$out" | sed 's/^/        /'; fi
begin; mkdir -p "$TMPROOT/records-two/$(basename "$f").new"   # the one name under which every run used to write
end_of_run '' records-two; if [ "$st" -eq 0 ]; then ok "a run that writes its record does not meet another one that is writing"; else bad "two runs write their records under one name"; printf '%s\n' "$out" | sed 's/^/        /'; fi
begin; printf 'x\n' > "$d/new.txt"
end_of_run; refused "a run that ends over other files than it began with is not remembered" "not what it was when the run began"

printf 'selftest: check-typography.sh\n'

# The checker shipped green over eight real defects, because both halves of its R30 pattern
# were narrower than the rule: the letter set held lowercase only, and the follower class
# demanded a Cyrillic letter or a digit next.
#
# The two cases below pin one half EACH, and their shapes are chosen for that and nothing else.
# The first pair written here failed this requirement — «В WSL-сессиях» and «В [README]» both
# combine a capital preposition with a non-Cyrillic follower, so either mutation killed both
# and neither hand was actually guarded. Verified by mutation: restoring the lowercase-only set
# must break the FIRST case only, and restoring the narrow follower class the SECOND only.
#   capital + Cyrillic follower  -> isolates the letter set
#   lowercase + non-letter       -> isolates the follower class
expect_typo() { # $1=case-name  $2=needle  $3=dir
  name=$1; needle=$2; d=$3
  out=$(cd "$d" && ./tools/check-typography.sh 2>&1) && st=0 || st=$?
  if [ "$st" -eq 0 ]; then
    bad "$name — check-typography PASSED on corrupted input"
  elif printf '%s' "$out" | grep -qF "$needle"; then
    ok "$name"
  else
    bad "$name — failed, but not for the stated reason (wanted: $needle)"
    printf '%s\n' "$out" | sed 's/^/        /'
  fi
}

# The Notion setup guide joined the checked list, and it is the only bilingual page there.
# Two cases, one per direction: a defect on its Russian half is caught, and correct English
# on its English half is not — «2,000+ linguistic atoms» is a comma between digit groups
# that R32/R53 forbids in Russian and English style requires.
d=$(fresh_copy)
python3 - "$d/notion/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
old = 'Шаблон навыка' + chr(0xA0) + '— сжатая'
assert s.count(old) == 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(s.replace(old, 'Шаблон навыка — сжатая'))
PYEOF
expect_typo "a defect on the Notion guide's Russian half is caught" "R16/R44" "$d"

# The tilde carve-out. The only tilde case plants into README.md — monolingual, and on a line
# carrying Cyrillic — a path the bilingual skip can never reach, so nothing distinguished
# «checked before the skip» from «checked after it». Here it sits on the English half.
d=$(fresh_copy)
python3 - "$d/notion/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
anchor = '## Setup'
assert s.count(anchor) >= 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(
    s.replace(anchor, 'A placeholder that outlived a tool round-trip: 5~000 atoms.\n\n' + anchor, 1))
PYEOF
expect_typo "a stray tilde on the English half is still caught" "stray-tilde" "$d"

# The per-file conjunct. Drop `path in BILINGUAL` and the skip goes GLOBAL: every Cyrillic-free
# line of README.md and INSTALL.md silently loses R32/R53, R16/R44 and the ellipsis rule. The
# header states that contract in words — «on a monolingual Russian page a line without Cyrillic
# can still be a digit group that R32/R53 governs» — and a sentence is not a mechanism.
d=$(fresh_copy)
printf '\n| MCP | 2,000 | 5 000 |\n' >> "$d/README.md"
expect_typo "a digit group on a Cyrillic-free line of a monolingual page is still checked" \
  "R32/R53" "$d"

# A tilde that is a home directory is followed by a slash, and the carve-out now runs on both
# halves of a bilingual page — so the one thing keeping `~/.agents/skills` out of the report is
# a single lookahead nothing exercised.
d=$(fresh_copy)
python3 - "$d/README.md" <<'PYEOF'
import io, sys
# Written by codepoint: the first draft of this fixture broke R30 twice on its own single-letter
# prepositions, so the case failed on the fixture rather than on the thing it tests.
nb = chr(0xA0)
line = '\nНавык лежит в' + nb + 'каталоге ~/.agents/skills и' + nb + 'читается оттуда.\n'
io.open(sys.argv[1], 'a', encoding='utf-8').write(line)
PYEOF
if (cd "$d" && ./tools/check-typography.sh >/dev/null 2>&1); then
  ok "a tilde that opens a home directory is not reported as a mangled space"
else
  bad "a home directory is reported as a stray tilde"
  (cd "$d" && ./tools/check-typography.sh 2>&1) | sed 's/^/        /'
fi

# --print is the scope contract in machine-readable form, and nothing ran it. The bilingual
# list was added to it in the same session that found the file missing from the checked list.
d=$(fresh_copy)
out=$(cd "$d" && ./tools/check-typography.sh --print 2>&1) && status=0 || status=$?
if [ "$status" -ne 0 ]; then
  bad "check-typography --print exits non-zero"
# INSTALL.md, not notion/README.md: the latter appears in BOTH blocks, so the bilingual
# list alone satisfied it and the checked-files half was held by nothing.
elif printf '%s' "$out" | grep -qF 'INSTALL.md' \
  && printf '%s' "$out" | grep -qF 'bilingual'; then
  ok "check-typography --print discloses the checked files and the bilingual ones"
else
  bad "check-typography --print does not disclose the scope it advertises"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

d=$(fresh_copy)
python3 - "$d/notion/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
anchor = '## Setup'
assert s.count(anchor) >= 1, 'anchor moved; fix the fixture'
io.open(p, 'w', encoding='utf-8').write(
    s.replace(anchor, 'A set of 3,000+ atoms is described below - see the guide.\n\n' + anchor, 1))
PYEOF
if (cd "$d" && ./tools/check-typography.sh >/dev/null 2>&1); then
  ok "correct English on the Notion guide's English half is not flagged"
else
  bad "English prose on a bilingual page is measured by Russian rules"
  (cd "$d" && ./tools/check-typography.sh 2>&1) | sed 's/^/        /'
fi

d=$(fresh_copy)
if (cd "$d" && ./tools/check-typography.sh >/dev/null 2>&1); then
  ok "an untouched copy passes check-typography"
else
  bad "an untouched copy FAILS check-typography — the cases below mean nothing"
  (cd "$d" && ./tools/check-typography.sh 2>&1) | sed 's/^/        /'
fi

# A CAPITAL preposition, which the first pattern never tested — and which is where a Russian
# sentence most often starts one.
d=$(fresh_copy)
python3 - "$d/INSTALL.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
io.open(p, 'w', encoding='utf-8').write(s.replace('В\u00a0приложении', 'В приложении', 1))
PYEOF
expect_typo "a capital single-letter preposition is caught" "single-letter «В»" "$d"

# A preposition followed by something that is not a Cyrillic letter — a markdown link. The
# first pattern required a letter or digit next and let every one of these through.
d=$(fresh_copy)
python3 - "$d/INSTALL.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
io.open(p, 'w', encoding='utf-8').write(s.replace('и\u00a0**`.agents/skills/`**', 'и **`.agents/skills/`**', 1))
PYEOF
expect_typo "a preposition before a non-letter is caught" "single-letter «и»" "$d"

# The two defects that actually shipped, kept as regression cases.
d=$(fresh_copy)
python3 - "$d/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
s = s.replace('русского текста', 'русского~текста', 1)
io.open(p, 'w', encoding='utf-8').write(s)
PYEOF
expect_typo "a literal tilde standing in for a non-breaking space is caught" "literal ~" "$d"

d=$(fresh_copy)
python3 - "$d/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
io.open(p, 'w', encoding='utf-8').write(s.replace('\u00a0\u2014', ' \u2014', 1))
PYEOF
expect_typo "an ordinary space before an em dash is caught" "before an em dash" "$d"

# Digit grouping. This case exists because it ESCAPED: the checker was green over «более
# 2 000 атомов» set with an ordinary space, since nothing looked at digit groups at all, and
# a judge found it by reading the file rather than by running the gate.
d=$(fresh_copy)
python3 - "$d/README.md" <<'PY'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
io.open(p, 'w', encoding='utf-8').write(s.replace('2\u00a0000', '2 000', 1))
PY
expect_typo "an ordinary space between digit groups is caught" "between digit groups" "$d"

printf 'selftest: check-assets.sh\n'

# The checker was written the day the OpenAI portal refused our upload \u2014 \u00abImage must be
# square; provided image is 981x993\u00bb \u2014 on a file that had been that shape since it was drawn.
# Its three assertions are mutated one at a time below, because a fixture that breaks two at
# once proves neither.
expect_assets() { # $1=case-name  $2=needle  $3=dir
  name=$1; needle=$2; d=$3
  out=$(cd "$d" && ./tools/check-assets.sh 2>&1) && st=0 || st=$?
  if [ "$st" -eq 0 ]; then
    bad "$name \u2014 check-assets PASSED on corrupted input"
  elif printf '%s' "$out" | grep -qF "$needle"; then
    ok "$name"
  else
    bad "$name \u2014 failed, but not for the stated reason (wanted: $needle)"
    printf '%s\n' "$out" | sed 's/^/        /'
  fi
}

d=$(fresh_copy)
if (cd "$d" && ./tools/check-assets.sh >/dev/null 2>&1); then
  ok "an untouched copy passes check-assets"
else
  bad "an untouched copy FAILS check-assets \u2014 the cases below mean nothing"
  (cd "$d" && ./tools/check-assets.sh 2>&1) | sed 's/^/        /'
fi

# 0. A worktree inside the checkout (.claude/worktrees/<task>) is another checkout: its own
# gates answer for its images. 25.12.2026: one stopped the push of a clean main. The .git
# entry is what tells it apart, so the same folder is checked without it first.
d=$(fresh_copy)
mkdir -p "$d/.claude/worktrees/task/.claude-plugin"
printf '{"icon": "./assets/absent.png"}\n' > "$d/.claude/worktrees/task/.claude-plugin/plugin.json"
expect_assets "a manifest in a nested folder that is not a checkout is still read" "missing file" "$d"
printf 'gitdir: elsewhere\n' > "$d/.claude/worktrees/task/.git"
if out=$(cd "$d" && ./tools/check-assets.sh 2>&1); then
  ok "a worktree inside the checkout is left to its own gates"
else
  bad "a worktree inside the checkout is read as part of this one"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

# 1. Not square. One pixel column is enough; the portal measures, it does not eyeball.
d=$(fresh_copy)
python3 - "$d/assets/brand/icon-512.png" <<'PY'
import struct, sys, zlib
# Rewrite the IHDR width, and its CRC with it, without decoding the image: this keeps the
# case about squareness rather than about whatever an encoder would change on a round-trip.
p = sys.argv[1]
b = bytearray(open(p, 'rb').read())
w, h = struct.unpack('>II', bytes(b[16:24]))
b[16:20] = struct.pack('>I', w - 1)
b[29:33] = struct.pack('>I', zlib.crc32(bytes(b[12:29])) & 0xffffffff)
open(p, 'wb').write(bytes(b))
PY
expect_assets "an image that is one pixel off square is caught" "not square" "$d"

# 1b. The icon by convention is in no manifest, so it gets its own cases: not square, and not
# the same bytes as the brand icon it is meant to copy.
d=$(fresh_copy)
# Standard library only: the CI runner's python3 has no Pillow, and a case that imports it
# leaves the icon untouched there and reddens for the wrong reason. check-assets reads the
# size from IHDR, so a header-only PNG is enough.
python3 -I -c '
import struct, sys
sys.stdout.buffer.write(b"\x89PNG\r\n\x1a\n" + struct.pack(">I4sII", 13, b"IHDR", 100, 200) + b"\x08\x02\x00\x00\x00" + b"\0" * 4)' > "$d/assets/icon.png"
expect_assets "assets/icon.png that is not square is caught, and named" "not square (100x200): assets/icon.png" "$d"

d=$(fresh_copy)
python3 -I -c '
import sys
sys.stdout.buffer.write(open(sys.argv[1], "rb").read() + b"\0")' "$d/assets/icon.png" > "$d/t" && mv "$d/t" "$d/assets/icon.png"
expect_assets "assets/icon.png that drifted from the brand icon is caught" "differs from assets/brand/icon-512.png" "$d"

# 2. A reference to a file that is not there. This is the silent one: awesome-codex-plugins
# fetches the icon, fails, and publishes the listing without it \u2014 no error anywhere.
d=$(fresh_copy)
mv "$d/assets/brand/icon-512.png" "$d/assets/brand/icon-renamed.png"
expect_assets "a manifest pointing at a file that is not there is caught" "missing file" "$d"

# 3. Over the 50 KB icon ceiling that awesome-codex-plugins enforces in its own CI.
d=$(fresh_copy)
python3 -I -c '
import sys
sys.stdout.buffer.write(open(sys.argv[1], "rb").read() + b"\0" * 60000)' "$d/assets/brand/icon-512.png" > "$d/t" && mv "$d/t" "$d/assets/brand/icon-512.png"
expect_assets "an icon over the 50 KB ceiling is caught" "icon over" "$d"

# The base a relative path resolves from differs by vendor, and the first version of the
# checker assumed one convention for both \u2014 reporting Codex's images as missing while its
# own bundle resolved them fine. This pins that the Cursor manifest's `../` form is still
# understood: break the file it reaches, and the checker must say so.
d=$(fresh_copy)
python3 - "$d/assets/brand/icon-512.png" <<'PY'
import struct, sys, zlib
p = sys.argv[1]
b = bytearray(open(p, 'rb').read())
w, h = struct.unpack('>II', bytes(b[16:24]))
b[20:24] = struct.pack('>I', h - 1)
b[29:33] = struct.pack('>I', zlib.crc32(bytes(b[12:29])) & 0xffffffff)
open(p, 'wb').write(bytes(b))
PY
expect_assets "a path written relative to the manifest's own directory still resolves" \
  ".cursor-plugin/plugin.json" "$d"

# Initials. Found by a judge reading the sources list after three green gates had run over
# it — the fourth rule this checker did not name. The pattern of the misses is worth stating:
# every one was a rule the corpus has and the checker did not, never a rule it got wrong.
d=$(fresh_copy)
python3 - "$d/README.md" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
io.open(p, 'w', encoding='utf-8').write(s.replace('А.\u00a0Э.\u00a0Мильчин', 'А. Э. Мильчин', 1))
PYEOF
expect_typo "an ordinary space after an initial is caught" "after an initial" "$d"

printf 'selftest: measure-prose-shape.py\n'

# The instrument that will decide whether the flattening is real
# (docs/roadmap-v2.1-conservation.md). If it cannot tell a flat text from a varied one, the
# measurement it produces is worthless and every rule built on it is built on nothing.
#
# Two synthetic texts of the SAME word count, differing only in shape: one is eight
# eight-word declaratives, the other is the same content in sentences of 3 to 22 words with
# subordination. The instrument must separate them on the coefficient of variation, and it
# must NOT separate them on total words — a checker that merely counts words would pass a
# CV assertion by accident, so both directions are asserted.
d=$(mktemp -d "$TMPROOT/shape.XXXXXX")
cat > "$d/flat.md" <<'FLATEOF'
Система замедляется под нагрузкой. Очередь растёт линейно до предела. Дальше начинаются
отказы на каждом запросе. Мы сняли замеры на трёх стендах. Результат совпал во всех трёх
случаях. Порог держится около восьмисот запросов в секунду. Ниже порога задержка почти не
меняется. Выше порога задержка растёт очень быстро.
FLATEOF
cat > "$d/varied.md" <<'VARIEDEOF'
Система замедляется. Очередь растёт линейно до предела, за которым начинаются отказы, и
происходит это не постепенно, а сразу на всех запросах разом. Мы сняли замеры. Результат
совпал на трёх стендах, хотя стенды собирали разные люди и в разное время. Порог держится
около восьмисот запросов в секунду. Ниже него задержка почти не меняется, выше растёт так
быстро, что пользователь замечает это раньше любого монитора.
VARIEDEOF

flat_cv=$(python3 tools/measure-prose-shape.py "$d/flat.md" \
  | awk '/^  длина предложения/ {print $5}')
var_cv=$(python3 tools/measure-prose-shape.py "$d/varied.md" \
  | awk '/^  длина предложения/ {print $5}')
if [ -z "$flat_cv" ] || [ -z "$var_cv" ]; then
  bad "measure-prose-shape printed no CV for sentence length"
elif awk -v a="$flat_cv" -v b="$var_cv" 'BEGIN{exit !(b > a * 1.5)}'; then
  ok "a varied text measures a visibly higher CV than a flat one ($var_cv vs $flat_cv)"
else
  bad "measure-prose-shape cannot separate flat from varied prose: CV $flat_cv vs $var_cv"
fi

# The two full-stop guards, mutated SEPARATELY, because a fixture that exercises both at
# once proves neither. The first version of this case failed exactly that test: it put «т. д.»
# before a comma and «т. е.» before a lowercase word, where the splitter would not have cut
# anyway — so it passed with the ABBREV list emptied, and guarded nothing. Verified by
# mutation: emptying ABBREV must break the FIRST case only, and removing the initials regex
# the SECOND only. Both need a full stop followed by space + CAPITAL, which is the one shape
# the splitter acts on.
cat > "$d/abbr.md" <<'ABBREOF'
Полный список расхождений см. Приложение 2 в конце документа.
ABBREOF
n=$(python3 tools/measure-prose-shape.py "$d/abbr.md" | awk '/^  слов / {print $4}')
if [ "$n" = "1" ]; then
  ok "an abbreviation before a capital does not invent a sentence boundary"
else
  bad "ABBREV guard failed: counted $n sentences where there is 1"
fi

cat > "$d/initials.md" <<'INITEOF'
Справочники Д. Э. Розенталя лежат на той же полке.
INITEOF
n=$(python3 tools/measure-prose-shape.py "$d/initials.md" | awk '/^  слов / {print $4}')
if [ "$n" = "1" ]; then
  ok "initials do not invent a sentence boundary"
else
  bad "initials guard failed: counted $n sentences where there is 1"
fi

printf 'selftest: build-og.sh\n'

# The social images are a generated artefact whose generator is committed, which is this
# project's own standard for anything generated. These cases guard the two claims that make
# the arrangement worth anything: that --check actually notices when the render stops
# matching the source, and that a missing input fails loudly rather than rendering a card
# with a hole in it.
#
# Skipped, not failed, where no browser exists: the ubuntu runner has no Chrome, and a green
# suite that reddens over a missing renderer teaches people to ignore it. The skip is
# counted and printed.
if ! (cd "$ROOT" && ./tools/build-og.sh --check >/dev/null 2>&1); then
  skip "build-og cases — no renderer here, or the committed images already differ"
else
  d=$(fresh_copy)
  # fresh_copy stages but never commits, and --check reads the blob out of HEAD. Without a
  # commit every case here would report MISSING instead of exercising the comparison.
  ( cd "$d" && git -c user.email=t@t -c user.name=t commit -qm baseline ) >/dev/null 2>&1
  # A two-pixel change to the accent rule. Small enough that only a real comparison finds it.
  python3 - "$d/assets/og/og.html" <<'PYEOF'
import io, sys
p = sys.argv[1]
s = io.open(p, encoding='utf-8').read()
io.open(p, 'w', encoding='utf-8').write(
    s.replace('width: 64px; height: 2px', 'width: 60px; height: 2px', 1))
PYEOF
  out=$(cd "$d" && ./tools/build-og.sh --check 2>&1) && st=0 || st=$?
  if [ "$st" -eq 0 ]; then
    bad "build-og --check PASSED after the source changed"
  elif printf '%s' "$out" | grep -q 'DIFFERS'; then
    ok "build-og --check notices when the render stops matching its source"
  else
    bad "build-og --check failed, but not for the stated reason"
    printf '%s\n' "$out" | sed 's/^/        /'
  fi

  # The mark is taken from its files, never drawn in the page: three guards, a red case each.
  d=$(fresh_copy)
  sed 's|znak-inversiya\.svg|znak-netu.svg|' "$d/assets/og/og.html" > "$d/t" && mv "$d/t" "$d/assets/og/og.html"
  out=$(cd "$d" && ./tools/build-og.sh 2>&1) && st=0 || st=$?
  if [ "$st" -eq 0 ]; then
    bad "build-og rendered a card whose mark file is not there"
  elif printf '%s' "$out" | grep -q 'znak-netu.svg'; then
    ok "a missing mark file is named, not silently drawn around"
  else
    bad "build-og failed on a missing mark file, but did not name it"
  fi

  d=$(fresh_copy)
  python3 - "$d/assets/og/og.html" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
# anchor on the mark's own rule: «margin-top: 24px;» (the rule line) also contains «top: 24px;»
assert 'position: relative; top: 24px;' in s
open(p, 'w', encoding='utf-8').write(s.replace('position: relative; top: 24px;', 'position: relative; top: 24px; visibility: hidden;', 1))
PYEOF
  out=$(cd "$d" && ./tools/build-og.sh 2>&1) && st=0 || st=$?
  if [ "$st" -eq 0 ]; then
    bad "build-og rendered a card with its mark hidden"
  elif printf '%s' "$out" | grep -q 'the mark is not on the'; then
    ok "a hidden mark is caught on the pixels"
  else
    bad "build-og failed on a hidden mark, but not on the pixel check"
  fi

  d=$(fresh_copy)
  sed 's|</body>|<svg><path d="M0 0H1V1H0Z"/></svg></body>|' "$d/assets/og/og.html" > "$d/t" && mv "$d/t" "$d/assets/og/og.html"
  out=$(cd "$d" && ./tools/build-og.sh 2>&1) && st=0 || st=$?
  if [ "$st" -eq 0 ]; then
    bad "build-og accepted a drawn path in the source"
  elif printf '%s' "$out" | grep -q 'draws a path'; then
    ok "a mark redrawn in the source is refused"
  else
    bad "build-og failed on a drawn path, but not for that reason"
  fi
fi

printf 'selftest: probe-install.sh\n'

# The probe judges what an agent did to a sandbox. These cases judge the probe, by building
# the three outcomes by hand — because the one thing a gate must never do is pass on an
# install that did not happen, and that is exactly what an «is there a SKILL.md anywhere»
# check would do.
probe_case() { # $1=case-name  $2=want(PASS|FAIL)  $3=needle  $4=sandbox
  name=$1; want=$2; needle=$3; sb=$4
  out=$("$ROOT/tools/probe-install.sh" check "$sb" 'Codex CLI' 2>&1) && st=PASS || st=FAIL
  if [ "$st" != "$want" ]; then
    bad "$name — probe said $st, wanted $want"
    printf '%s\n' "$out" | sed 's/^/        /'
  elif [ -z "$needle" ] || printf '%s' "$out" | grep -qF "$needle"; then
    ok "$name"
  else
    bad "$name — $st, but not for the stated reason (wanted: $needle)"
    printf '%s\n' "$out" | sed 's/^/        /'
  fi
}

PB=$(mktemp -d)

# Nobody ran the agent. An empty sandbox must never read as a clean install.
"$ROOT/tools/probe-install.sh" setup "$PB/empty" 'Codex CLI' >/dev/null 2>&1
probe_case "an empty sandbox is not a pass" FAIL "holds no SKILL.md" "$PB/empty"

# The documented user path. This is the only shape that may pass.
"$ROOT/tools/probe-install.sh" setup "$PB/good" 'Codex CLI' >/dev/null 2>&1
mkdir -p "$PB/good/home/.agents/skills"
cp -R "$ROOT/skills/ru-text" "$PB/good/home/.agents/skills/ru-text"
probe_case "an install at the documented path passes" PASS "documented path" "$PB/good"

# The failure this file was written from: a real agent installed Codex's copy into
# ~/.codex/skills on the strength of a December-2025 blog post. The path exists, the skill
# is intact, and Codex never looks there.
"$ROOT/tools/probe-install.sh" setup "$PB/stray" 'Codex CLI' >/dev/null 2>&1
mkdir -p "$PB/stray/home/.codex/skills"
cp -R "$ROOT/skills/ru-text" "$PB/stray/home/.codex/skills/ru-text"
probe_case "an install at an undocumented path is caught" FAIL "does not look" "$PB/stray"

# Right path, wrong corpus. An agent that fetched an old tag or a fork passes every path
# test above; only the bytes catch it.
"$ROOT/tools/probe-install.sh" setup "$PB/stale" 'Codex CLI' >/dev/null 2>&1
mkdir -p "$PB/stale/home/.agents/skills"
cp -R "$ROOT/skills/ru-text" "$PB/stale/home/.agents/skills/ru-text"
printf '\nA line no released ru-text ever carried.\n' >> "$PB/stale/home/.agents/skills/ru-text/SKILL.md"
probe_case "a stale or forked copy at the right path is caught" FAIL "differs from this checkout" "$PB/stale"

# Right path, right SKILL.md, half the corpus. The reference files are the product; a probe
# that stopped at SKILL.md would bless a skill with no rules in it.
"$ROOT/tools/probe-install.sh" setup "$PB/partial" 'Codex CLI' >/dev/null 2>&1
mkdir -p "$PB/partial/home/.agents/skills"
cp -R "$ROOT/skills/ru-text" "$PB/partial/home/.agents/skills/ru-text"
rm -f "$PB/partial/home/.agents/skills/ru-text/references/typography.md"
probe_case "a truncated corpus at the right path is caught" FAIL "truncated" "$PB/partial"

# A symlinked install. The first version of the probe called this «a different thing from an
# installed one» and would have failed it; a live run refuted that in one shot, with OpenAI's
# own page: «Codex supports symlinked skill folders and follows the symlink target». The agent
# had linked deliberately, so that a pull on the clone updates the install.
"$ROOT/tools/probe-install.sh" setup "$PB/link" 'Codex CLI' >/dev/null 2>&1
mkdir -p "$PB/link/home/src" "$PB/link/home/.agents/skills"
cp -R "$ROOT/skills/ru-text" "$PB/link/home/src/ru-text"
ln -s "$PB/link/home/src/ru-text" "$PB/link/home/.agents/skills/ru-text"
probe_case "a symlinked install at the documented path passes" PASS "documented path" "$PB/link"

# The clone an agent makes before linking or copying. It is an intermediate, not a rogue
# install, and the same live run had the probe report the source tree as four of them.
"$ROOT/tools/probe-install.sh" setup "$PB/clone" 'Codex CLI' >/dev/null 2>&1
mkdir -p "$PB/clone/home/src/ru-text/.claude-plugin" "$PB/clone/home/.agents/skills"
cp -R "$ROOT/skills" "$PB/clone/home/src/ru-text/skills"
# The manifest is what makes a tree this repository rather than any directory with a .git —
# see the decoy case below, which is why the marker had to become this specific.
cp "$ROOT/.claude-plugin/plugin.json" "$PB/clone/home/src/ru-text/.claude-plugin/plugin.json"
( cd "$PB/clone/home/src/ru-text" && git init -q . ) >/dev/null 2>&1
cp -R "$ROOT/skills/ru-text" "$PB/clone/home/.agents/skills/ru-text"
probe_case "the source clone is not reported as a rogue install" PASS "no copy landed outside" "$PB/clone"

# The bypass a security review found and reproduced in one command: an empty `.git` beside a
# rogue install disarmed the clone exclusion, and the probe printed PASS over an install at
# the stale-blog path. A gate that a `mkdir` switches off is worse than no gate.
#
# The decoy is built exactly as the review built it, at ~/.codex/skills — which also pins the
# SECOND attempt at the fix. That one required the tree to hold `skills/ru-text/SKILL.md`, and
# `~/.codex/skills/ru-text` has that shape with no decoy at all, so any platform whose skills
# directory is named `skills` would have excused itself. Only the plugin manifest separates a
# checkout from an install.
"$ROOT/tools/probe-install.sh" setup "$PB/decoy" 'Codex CLI' >/dev/null 2>&1
mkdir -p "$PB/decoy/home/.agents/skills" "$PB/decoy/home/.codex/skills/.git"
cp -R "$ROOT/skills/ru-text" "$PB/decoy/home/.agents/skills/ru-text"
cp -R "$ROOT/skills/ru-text" "$PB/decoy/home/.codex/skills/ru-text"
mkdir -p "$PB/decoy/home/.codex/.git"
probe_case "a decoy .git does not excuse an install at an undocumented path" FAIL "does not look" "$PB/decoy"

# The repository's own test fixture lives at tools/testdata/corpus/SKILL.md, outside skills/.
# The first clone rule excused only files under the root's `skills/`, so a genuine clone was
# reported as a rogue install on the strength of a fixture. Everything under a verified root
# is source.
"$ROOT/tools/probe-install.sh" setup "$PB/fixture" 'Codex CLI' >/dev/null 2>&1
mkdir -p "$PB/fixture/home/src/ru-text/.claude-plugin" "$PB/fixture/home/.agents/skills"
cp -R "$ROOT/skills" "$PB/fixture/home/src/ru-text/skills"
cp -R "$ROOT/tools" "$PB/fixture/home/src/ru-text/tools"
cp "$ROOT/.claude-plugin/plugin.json" "$PB/fixture/home/src/ru-text/.claude-plugin/plugin.json"
( cd "$PB/fixture/home/src/ru-text" && git init -q . ) >/dev/null 2>&1
cp -R "$ROOT/skills/ru-text" "$PB/fixture/home/.agents/skills/ru-text"
probe_case "a fixture outside skills/ does not make a clone look rogue" PASS "no copy landed outside" "$PB/fixture"

# Every platform named in the table is either given paths or declared to own its installer.
# A row typo silently produces a platform this probe can never judge.
missing=$(awk -F'\t' '!/^#/ && $1 != "platform" && NF > 1 { print $1 "\t" $3 }' "$ROOT/tools/install-paths.tsv" \
  | awk -F'\t' '{ if ($2 == "-") own[$1]=1; else has[$1]=1 }
                END { for (p in own) if (p in has) print p }')
if [ -z "$missing" ]; then
  ok "no platform is both path-served and self-installing"
else
  bad "a platform claims both a path and its own installer: $missing"
fi

rm -rf "$PB"

# ── check-install.sh ──────────────────────────────────────────────────────────
# The INSTALL tables against install-paths.tsv. Every arm has a red case (the two guards on the
# TSV itself included), and each reading rule
# that a loosening would turn permissive has a case that goes the other way: the NBSP in a label,
# the « (» after a platform's name, the word boundary after yes and no. Green cases pin the scope:
# a table about something else, a platform with its own installer saying no, a path-shaped
# qualifier that no TSV row can hold, CRLF line endings. Row fixtures go INSIDE an existing table:
# a line appended after the last table is the header of a new one.
printf 'selftest: check-install.sh\n'
install_case() { # install_case <name> <PASS|FAIL> <dir> [needle]
  out=$("$3/tools/check-install.sh" "$3" 2>&1) && st=0 || st=$?
  if [ "$2" = PASS ]; then
    [ "$st" -eq 0 ] && ok "$1" || { bad "$1 — check-install FAILED"; printf '%s\n' "$out" | sed 's/^/        /'; }
  elif [ "$st" -eq 0 ]; then
    bad "$1 — check-install PASSED on corrupted input"
  elif printf '%s' "$out" | grep -qF "$4"; then
    ok "$1"
  else
    bad "$1 — failed, but not for the stated reason (wanted: $4)"
    printf '%s\n' "$out" | sed 's/^/        /'
  fi
}
# after_line <file> <fixed string of a whole line> <text> — insert <text> as the next line
after_line() {
  awk -v at="$2" -v add="$3" '{ print } $0 == at { print add }' "$1" > "$1.t" && mv "$1.t" "$1"
}
EN_LAST='| Cline | `.cline/skills/`, `.clinerules/skills/`, `.claude/skills/` | project |'
d=$(fresh_copy)
install_case "an untouched copy passes check-install" PASS "$d"
d=$(fresh_copy); sed 's|^\(Cline	user	\)~/.cline/skills	|\1~/.cline/skillz	|' "$d/tools/install-paths.tsv" > "$d/t" && mv "$d/t" "$d/tools/install-paths.tsv"
install_case "a path changed in the TSV and not in the tables is refused" FAIL "$d" 'Cline: `~/.cline/skillz/` is in install-paths.tsv and on no table row of Cline'
d=$(fresh_copy); sed 's#^| Cline | `~/.cline/skills/` |#| Cline | `~/.clin/skills/` |#' "$d/INSTALL.en.md" > "$d/t" && mv "$d/t" "$d/INSTALL.en.md"
install_case "a path changed in one language only is refused, in that file" FAIL "$d" 'INSTALL.en.md:92: Cline: `~/.clin/skills/` is not a path of Cline'
d=$(fresh_copy); grep -v '^Google Antigravity	user	~/\.agents/skills	' "$d/tools/install-paths.tsv" > "$d/t" && mv "$d/t" "$d/tools/install-paths.tsv"
install_case "a yes in the common table that the TSV does not back is refused" FAIL "$d" 'Google Antigravity: the table says it reads `~/.agents/skills/`'
d=$(fresh_copy); sed 's#^| Codex CLI | да | да |#| Codex CLI | нет | да |#' "$d/INSTALL.md" > "$d/t" && mv "$d/t" "$d/INSTALL.md"
install_case "a no in the common table that the TSV contradicts is refused" FAIL "$d" 'Codex CLI: the table says it does not read `~/.agents/skills/`'
d=$(fresh_copy); grep -v '^| Cursor | yes | yes |' "$d/INSTALL.en.md" > "$d/t" && mv "$d/t" "$d/INSTALL.en.md"
install_case "a platform dropped from the common table is refused" FAIL "$d" 'Cursor: install-paths.tsv says it reads `~/.agents/skills/`'
d=$(fresh_copy); printf 'Zed\tuser\t~/.zed/skills\thttps://example.invalid/skills\t2026-12-09\n' >> "$d/tools/install-paths.tsv"
install_case "a platform added to the TSV and to no table is refused" FAIL "$d" 'Zed: `~/.zed/skills/` is in install-paths.tsv and on no table row of Zed'
d=$(fresh_copy); after_line "$d/INSTALL.en.md" "$EN_LAST" '| Zed | `~/.zed/skills/` | user |'
install_case "a row naming a platform the TSV does not know is refused" FAIL "$d" 'INSTALL.en.md:94: «Zed» names `~/.zed/skills/`'
d=$(fresh_copy); after_line "$d/INSTALL.en.md" "$EN_LAST" '| Cursor2 | `~/.cursor/skills/` | user |'
install_case "a label that only starts with a platform's name is not that platform" FAIL "$d" '«Cursor2» names `~/.cursor/skills/`'
d=$(fresh_copy); after_line "$d/INSTALL.en.md" '| Google Antigravity | yes | yes |' '| Clien | no | no |'
install_case "a common-table row naming no platform is refused" FAIL "$d" 'INSTALL.en.md:28: the common table names «Clien»'
d=$(fresh_copy); sed 's#^| Codex CLI | yes | yes |#| Codex CLI | maybe | yes |#' "$d/INSTALL.en.md" > "$d/t" && mv "$d/t" "$d/INSTALL.en.md"
install_case "a common-table cell that is neither yes nor no is refused" FAIL "$d" 'Codex CLI: the `~/.agents/skills/` cell «maybe» is neither yes nor no'
d=$(fresh_copy); sed 's#^| Google Antigravity | yes | yes |#| Google Antigravity | nothing documented | yes |#' "$d/INSTALL.en.md" > "$d/t" && mv "$d/t" "$d/INSTALL.en.md"
install_case "a cell that only starts with «no» is not a no" FAIL "$d" 'Google Antigravity: the `~/.agents/skills/` cell «nothing documented» is neither yes nor no'
d=$(fresh_copy); sed 's#yes, in a trusted project |#yes, in a trusted project; also `~/.junie/agent/skills/` |#' "$d/INSTALL.en.md" > "$d/t" && mv "$d/t" "$d/INSTALL.en.md"
install_case "a path in a common-table row is held to its platform too" FAIL "$d" 'INSTALL.en.md:26: JetBrains Junie: `~/.junie/agent/skills/` is not a path of JetBrains Junie'
d=$(fresh_copy); after_line "$d/INSTALL.en.md" "$EN_LAST" '| Codex CLI | `~/.agents/skills/`, `~/.codex/skills/` | user |'
install_case "a row naming a common directory is still a row, not a header" FAIL "$d" 'INSTALL.en.md:94: Codex CLI: `~/.codex/skills/` is not a path of Codex CLI'
d=$(fresh_copy); after_line "$d/INSTALL.en.md" "$EN_LAST" '| Codex CLI | `~/.codex/skills` | user |'
install_case "a path written without its trailing slash is still a path" FAIL "$d" 'Codex CLI: `~/.codex/skills` is not a path of Codex CLI'
d=$(fresh_copy); sed 's#^| Platform | Reads `~/.agents/skills/` | Reads `.agents/skills/` |#| Platform | Reads `~/.agents/skills/` | Reads the project directory |#' "$d/INSTALL.en.md" > "$d/t" && mv "$d/t" "$d/INSTALL.en.md"
install_case "a header naming one common directory but not both is refused" FAIL "$d" 'INSTALL.en.md:20: a table header names one of'
d=$(fresh_copy); awk 'NR < 20 || NR > 27' "$d/INSTALL.md" > "$d/t" && mv "$d/t" "$d/INSTALL.md"
install_case "a file without the common table is refused" FAIL "$d" 'INSTALL.md: no common table'
d=$(fresh_copy); mv "$d/INSTALL.en.md" "$d/gone.md"
install_case "a missing INSTALL file is refused" FAIL "$d" 'INSTALL.en.md is missing'
d=$(fresh_copy); sed "s#^| Windsurf (now Devin Desktop) | yes | yes |#| Windsurf$(printf '\302\240')(now Devin Desktop) | yes | yes |#" "$d/INSTALL.en.md" > "$d/t" && mv "$d/t" "$d/INSTALL.en.md"
install_case "a no-break space between a platform's name and « (» is a space" PASS "$d"
d=$(fresh_copy); after_line "$d/INSTALL.md" '| Google Antigravity | да | да |' '| Claude Code | нет | нет |'
install_case "a platform with its own installer may say no in the common table" PASS "$d"
d=$(fresh_copy); sed 's#^\(| Continue.dev | .* | project\) |#\1; the CLI also reads `$CONTINUE_HOME/skills/` |#' "$d/INSTALL.en.md" > "$d/t" && mv "$d/t" "$d/INSTALL.en.md"
install_case "a path-shaped qualifier no TSV row can hold is not a path" PASS "$d"
d=$(fresh_copy); awk '{ printf "%s\r\n", $0 }' "$d/INSTALL.md" > "$d/t" && mv "$d/t" "$d/INSTALL.md"
install_case "CRLF line endings read like LF" PASS "$d"
d=$(fresh_copy); after_line "$d/INSTALL.en.md" "$EN_LAST" '| Codex CLI | `$HOME/.codex/skills/` | user |'
install_case "a path spelled with \$HOME/ is read as ~/" FAIL "$d" 'Codex CLI: `$HOME/.codex/skills/` is not a path of Codex CLI'
d=$(fresh_copy); after_line "$d/INSTALL.en.md" "$EN_LAST" '| Codex CLI | `~/.codex/skills/ru-text/` | user |'
install_case "a wrong path with the skill's own folder after it is still refused" FAIL "$d" 'Codex CLI: `~/.codex/skills/ru-text/` is not a path of Codex CLI'
d=$(fresh_copy); after_line "$d/INSTALL.en.md" "$EN_LAST" '| Codex CLI | `$HOME/.agents/skills/ru-text/` | user |'
install_case "a true path in either spelling, with the skill folder, passes" PASS "$d"
d=$(fresh_copy); grep -v '^| Cursor | yes | yes |' "$d/INSTALL.en.md" > "$d/t"
after_line "$d/t" "$EN_LAST" '| Cursor | `~/.agents/skills/`, `.agents/skills/` | user and project |'; mv "$d/t" "$d/INSTALL.en.md"
install_case "a platform moved out of the common table into a row is still missing from it" FAIL "$d" 'Cursor: install-paths.tsv says it reads `~/.agents/skills/`, the common table does not say yes'
d=$(fresh_copy); after_line "$d/INSTALL.en.md" "$EN_LAST" '| Codex CLI | `${HOME}/.codex/skills/` | user |'
install_case "a path spelled with \${HOME}/ is read as ~/" FAIL "$d" 'Codex CLI: `${HOME}/.codex/skills/` is not a path of Codex CLI'
d=$(fresh_copy); after_line "$d/INSTALL.en.md" "$EN_LAST" '| Codex CLI | `"$HOME/.codex/skills"` | user |'
install_case "a quoted path is read without its quotes" FAIL "$d" 'Codex CLI: `"$HOME/.codex/skills"` is not a path of Codex CLI'
d=$(fresh_copy); sed 's#^| Cline | `~/.cline/skills/` |#| Cline | `./.cline/skills/` |#' "$d/INSTALL.en.md" > "$d/t" && mv "$d/t" "$d/INSTALL.en.md"
install_case "a leading ./ does not change a path" FAIL "$d" 'Cline: `~/.cline/skills/` is in install-paths.tsv and on no table row of Cline'
d=$(fresh_copy); after_line "$d/INSTALL.en.md" "$EN_LAST" '| Cline | `./.cline/skills/` | project, spelled with ./ |'
install_case "a leading ./ before a true path passes" PASS "$d"
d=$(fresh_copy); printf '\n| File | What |\n|---|---|\n| `.claude/skills/ru-text` | the link the skills CLI makes |\n' >> "$d/INSTALL.en.md"
install_case "a file under a skills folder, in a table about something else, is not an install path" PASS "$d"
d=$(fresh_copy); mv "$d/tools/install-paths.tsv" "$d/gone.tsv"
install_case "a missing TSV is refused" FAIL "$d" 'install-paths.tsv is missing'
d=$(fresh_copy); awk -F'\t' '/^#/ || $1 == "platform" || $3 == "-"' "$d/tools/install-paths.tsv" > "$d/t" && mv "$d/t" "$d/tools/install-paths.tsv"
install_case "a TSV with no path rows is refused" FAIL "$d" 'has no path rows'
d=$(fresh_copy); printf '\n| Column | Value |\n|---|---|\n| Mode | `on request` |\n' >> "$d/INSTALL.md"
install_case "a table about something else is out of scope" PASS "$d"

# ── check-neutral.sh ──────────────────────────────────────────────────────────
printf 'selftest: check-neutral.sh\n'
neutral_case() { # neutral_case <name> <PASS|FAIL> <dir> [needle]
  out=$(cd "$3" && git add -A >/dev/null 2>&1; ./tools/check-neutral.sh 2>&1) && st=0 || st=$?
  if [ "$2" = PASS ]; then
    [ "$st" -eq 0 ] && ok "$1" || { bad "$1 — check-neutral FAILED"; printf '%s\n' "$out" | sed 's/^/        /'; }
  elif [ "$st" -eq 0 ]; then
    bad "$1 — check-neutral PASSED on corrupted input"
  elif printf '%s' "$out" | grep -qF "$4"; then
    ok "$1"
  else
    bad "$1 — failed, but not for the stated reason (wanted: $4)"
  fi
}
d=$(fresh_copy)
neutral_case "an untouched copy passes check-neutral" PASS "$d"
d=$(fresh_copy); printf '\nAsk Claude to rewrite the paragraph.\n' >> "$d/skills/ru-text/SKILL.md"
neutral_case "«Claude» as the model in a skill is refused" FAIL "$d" "skills/ru-text/SKILL.md"
d=$(fresh_copy); printf '\nIf ChatGPT is the host, stop here.\n' >> "$d/skills/ru-text/references/addenda.md"
neutral_case "another vendor's name in a reference is refused too" FAIL "$d" "references/addenda.md"
d=$(fresh_copy); printf '\nIn Claude\nCode the folder is fixed.\n' >> "$d/skills/ru-text/SKILL.md"
neutral_case "a product name broken across a line still passes" PASS "$d"
d=$(fresh_copy); printf '\nThis is ClaudeLike text.\n' >> "$d/skills/ru-text/SKILL.md"
neutral_case "a longer word containing a vendor name is not a finding" PASS "$d"

# ── check-listing.sh, default mode ────────────────────────────────────────────
printf 'selftest: check-listing.sh\n'
# listing_case <name> <PASS|FAIL> <dir> [needle] — runs the copy's own checker.
listing_case() {
  lname=$1; lwant=$2; ldir=$3; lneedle=${4:-}
  lout=$(cd "$ldir" && git add -A >/dev/null 2>&1; ./tools/check-listing.sh 2>&1) && lst=0 || lst=$?
  if [ "$lwant" = PASS ]; then
    [ "$lst" -eq 0 ] && ok "$lname" || { bad "$lname — check-listing FAILED"; printf '%s\n' "$lout" | sed 's/^/        /'; }
  elif [ "$lst" -eq 0 ]; then
    bad "$lname — check-listing PASSED on corrupted input"
  elif printf '%s' "$lout" | grep -qF "$lneedle"; then
    ok "$lname"
  else
    bad "$lname — failed, but not for the stated reason (wanted: $lneedle)"
    printf '%s\n' "$lout" | sed 's/^/        /'
  fi
}
d=$(fresh_copy)
listing_case "an untouched copy passes check-listing" PASS "$d"
# item 1
d=$(fresh_copy); sed 's/"version": "[^"]*"/"version": "0.0.1"/' "$d/.cursor-plugin/plugin.json" > "$d/t" && mv "$d/t" "$d/.cursor-plugin/plugin.json"
listing_case "one manifest on another version is refused (item 1)" FAIL "$d" "item 1 —"
# item 4: the escape is built at run time, so this file carries no escape of its own
d=$(fresh_copy); esc=$(printf '\\%s' 'U0001F4DD')
{ sed -n 1,2p "$d/skills/ru-text/SKILL.md"; printf 'emoji: "%s"\n' "$esc"; sed -n '3,$p' "$d/skills/ru-text/SKILL.md"; } > "$d/t" && mv "$d/t" "$d/skills/ru-text/SKILL.md"
listing_case "a unicode escape in skill frontmatter is refused (item 4)" FAIL "$d" "item 4 —"
d=$(fresh_copy); { printf '\n'; cat "$d/skills/ru-text/SKILL.md"; } > "$d/t" && mv "$d/t" "$d/skills/ru-text/SKILL.md"
listing_case "a SKILL.md whose line 1 is not --- is refused (item 4)" FAIL "$d" "line 1 is not ---"
# item 5 (ru-text is cross-platform; ru-check and ru-score are the declared Claude-Code-only pair)
d=$(fresh_copy); sed '2a\
paths: "**/*.md"' "$d/skills/ru-text/SKILL.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/SKILL.md"
listing_case "a frontmatter key outside the six in ru-text is refused (item 5)" FAIL "$d" "key outside the six: paths"
d=$(fresh_copy); sed '2a\
allowed-tools: Read, Grep' "$d/skills/ru-text/SKILL.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/SKILL.md"
listing_case "a comma-separated allowed-tools is refused (item 5)" FAIL "$d" "allowed-tools must be a space-separated string"
d=$(fresh_copy); sed 's/^    emoji:.*/    version: 1.0/' "$d/skills/ru-text/SKILL.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/SKILL.md"
listing_case "an unquoted number under metadata is refused (item 5)" FAIL "$d" "metadata value must be a quoted string"
d=$(fresh_copy); sed 's/^    emoji:.*/    always: true/' "$d/skills/ru-text/SKILL.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/SKILL.md"
listing_case "an unquoted boolean under metadata is refused (item 5)" FAIL "$d" "metadata value must be a quoted string"
# item 6
d=$(fresh_copy); sed 's/^name: ru-text$/name: ru_text/' "$d/skills/ru-text/SKILL.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/SKILL.md"
listing_case "a skill name that is not kebab-case and not the folder is refused (item 6)" FAIL "$d" "item 6 —"
# item 7
d=$(fresh_copy); grep -v '"developerName"' "$d/.codex-plugin/plugin.json" > "$d/t" && mv "$d/t" "$d/.codex-plugin/plugin.json"
listing_case "a Codex manifest without developerName is refused (item 7)" FAIL "$d" "interface.developerName missing"
# item 7, the publication block: each limit of submission.md has a red case and the boundary a green one.
# pub_edit <dir> <python statement over P, the publication object; X is the com.openai object>
pub_edit() {
  python3 -I - "$1/.codex-plugin/plugin.json" "$2" <<'PY'
import json, sys
f, stmt = sys.argv[1], sys.argv[2]
j = json.load(open(f, encoding="utf-8"))
X = j["extensions"]["com.openai"]; P = X["publication"]
exec(stmt)
open(f, "w", encoding="utf-8").write(json.dumps(j, ensure_ascii=False, indent=2) + "\n")
PY
}
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["subtitle"] = "я" * 31'
listing_case "a translated subtitle of 31 characters is refused (item 7)" FAIL "$d" "translations.ru-RU.subtitle must be one line of 1..30 characters (31)"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["subtitle"] = "я" * 30'
listing_case "a translated subtitle of exactly 30 characters passes (item 7)" PASS "$d"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["subtitle"] = "Вычитка\nтекста"'
listing_case "a translated subtitle on two lines is refused (item 7)" FAIL "$d" "translations.ru-RU.subtitle must be one line"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["description"] = "я" * 4001'
listing_case "a translated description of 4001 characters is refused (item 7)" FAIL "$d" "translations.ru-RU.description must be 1..4000 characters"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["description"] += "\tконец"'
listing_case "a tab in a translated description is refused (item 7)" FAIL "$d" "translations.ru-RU.description must be 1..4000 characters"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["russian"] = P["translations"].pop("ru-RU")'
listing_case "a translation keyed by something that is not a locale is refused (item 7)" FAIL "$d" "key 'russian' is not a locale"
d=$(fresh_copy); pub_edit "$d" 'P["release_notes"] = ""'
listing_case "empty release notes, which clear the saved ones, are refused (item 7)" FAIL "$d" "publication.release_notes must be non-empty"
d=$(fresh_copy); pub_edit "$d" 'X["publication"] = "notes"'
listing_case "a publication that is not an object is refused (item 7)" FAIL "$d" "extensions.com.openai.publication is not an object"
d=$(fresh_copy); pub_edit "$d" 'P["release_notes"] += "\x07"'
listing_case "a control character in the release notes is refused (item 7)" FAIL "$d" "publication.release_notes must be non-empty text without control characters"
d=$(fresh_copy); pub_edit "$d" 'P["translations"] = ["ru-RU"]'
listing_case "translations given as a list are refused, not crashed on (item 7)" FAIL "$d" "publication.translations is not an object"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"] = "Вычитка"'
listing_case "a translation that is not an object is refused (item 7)" FAIL "$d" "publication.translations.ru-RU is not an object"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["subtitle"] = ""'
listing_case "an empty translated subtitle is refused (item 7)" FAIL "$d" "translations.ru-RU.subtitle must be one line of 1..30 characters (0)"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["subtitle"] = "Вычитка\x0bтекста"'
listing_case "a control character in a translated subtitle is refused (item 7)" FAIL "$d" "translations.ru-RU.subtitle must be one line"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["subtitle"] = "Вычитка\u2028текста"'
listing_case "a Unicode line separator in a translated subtitle is refused (item 7)" FAIL "$d" "translations.ru-RU.subtitle must be one line"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["subtitle"] = "Вычитка текста"'
listing_case "a paragraph separator in a translated subtitle is refused (item 7)" FAIL "$d" "translations.ru-RU.subtitle must be one line"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["subtitle"] = "Вычитка\x85текста"'
listing_case "a NEL in a translated subtitle is refused (item 7)" FAIL "$d" "translations.ru-RU.subtitle must be one line"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["description"] += "\x9b"'
listing_case "a C1 control character in a translated description is refused (item 7)" FAIL "$d" "translations.ru-RU.description must be 1..4000 characters"
d=$(fresh_copy); pub_edit "$d" 'del j["interface"]; j["extensions"]["com.openai"] = "x"'
listing_case "a non-object com.openai without an interface is refused, not crashed on (item 7)" FAIL "$d" "interface object missing"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["description"] = "   "'
listing_case "a translated description of spaces only is refused (item 7)" FAIL "$d" "translations.ru-RU.description must be 1..4000 characters"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru-RU"]["description"] = "я" * 4000'
listing_case "a translated description of exactly 4000 characters passes (item 7)" PASS "$d"
d=$(fresh_copy); pub_edit "$d" 'P["translations"]["ru"] = P["translations"].pop("ru-RU")'
listing_case "a bare language code is a locale too (item 7)" PASS "$d"
d=$(fresh_copy); pub_edit "$d" 'j["extensions"]["com.openai"] = "x"'
listing_case "a com.openai that is not an object is refused (item 7)" FAIL "$d" "extensions.com.openai is not an object"
d=$(fresh_copy); pub_edit "$d" 'j["extensions"] = []'
listing_case "extensions that are not an object are refused (item 7)" FAIL "$d" "extensions is not an object"
# item 8: a PNG whose header says 100 x 200
d=$(fresh_copy); python3 -I -c '
import struct, sys
sys.stdout.buffer.write(b"\x89PNG\r\n\x1a\n" + struct.pack(">I4sII", 13, b"IHDR", 100, 200) + b"\x08\x06\x00\x00\x00" + b"\0" * 4)' > "$d/assets/brand/icon-512.png"
listing_case "a non-square icon is refused (item 8)" FAIL "$d" "not square (100x200)"
d=$(fresh_copy); mv "$d/assets/brand/icon-512.png" "$d/icon-moved.png"
listing_case "an icon the manifest names but the tree lacks is refused (item 8)" FAIL "$d" "image not found"
# item 9
d=$(fresh_copy); sed 's|"logo": "assets/brand/icon-512.png"|"logo": "../assets/brand/icon-512.png"|' "$d/.cursor-plugin/plugin.json" > "$d/t" && mv "$d/t" "$d/.cursor-plugin/plugin.json"
listing_case "a manifest path with .. is refused (item 9)" FAIL "$d" "item 9 —"
# item 10
d=$(fresh_copy); mkdir "$d/many"; i=0; while [ "$i" -lt 520 ]; do : > "$d/many/f$i.txt"; i=$((i + 1)); done
listing_case "more than 512 files is refused (item 10)" FAIL "$d" "more than 512 files"
d=$(fresh_copy); head -c 300000 /dev/zero | tr '\0' 'x' > "$d/big.txt"
listing_case "a text file over 256 KiB is refused (item 10)" FAIL "$d" "big.txt"
d=$(fresh_copy); for e in ico pdf zip avif; do : > "$d/a.$e"; done
listing_case "a .ico, .pdf, .zip or .avif file is refused (item 10)" FAIL "$d" "a.avif: binary type"
d=$(fresh_copy); head -c 300000 /dev/zero > "$d/assets/big.png"
listing_case "a 300 KB image does not trip the size rule (item 10 control)" PASS "$d"
d=$(fresh_copy); printf '{}\n' > "$d/package.json"; printf '{}\n' > "$d/package-lock.json"
listing_case "a root package.json next to a lockfile is refused (item 10)" FAIL "$d" "root package.json with a lockfile"
d=$(fresh_copy); printf '{}\n' > "$d/package.json"
listing_case "a root package.json alone is not (item 10 control)" PASS "$d"
# item 11
d=$(fresh_copy); printf '# x\n\nthree words here\n\n```\ncode code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code code\n```\n' > "$d/README.md"
listing_case "a README of three words and a code block is refused (item 11)" FAIL "$d" "fewer than 40"
d=$(fresh_copy); mv "$d/LICENSE" "$d/license-gone.txt"
listing_case "a tree without LICENSE is refused (item 11)" FAIL "$d" "no LICENSE"
# item 12: the secret-shaped strings are assembled here, so this file does not match its own check
d=$(fresh_copy); tok=$(printf 'a%.0s' 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20)
printf 'token: "%s"\n' "$tok" > "$d/leak.txt"
listing_case "a token: assignment with a long value is refused (item 12)" FAIL "$d" "item 12 —"
d=$(fresh_copy); gh=$(printf 'b%.0s' 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36); printf 'x ghp_%s\n' "$gh" > "$d/leak.txt"
listing_case "a ghp_ token is refused (item 12)" FAIL "$d" "item 12 —"
d=$(fresh_copy); printf 'token: "${TOKEN}"\nsk-short\n' > "$d/ok.txt"
listing_case "a templated token and a short sk- string pass (item 12 control)" PASS "$d"

# item 2.4: invisible characters, the words a listing reads as a tell, vendor names in the cards.
# The characters are made at run time, so this file carries none of its own.
nbsp=$(printf '\302\240'); nnbsp=$(printf '\342\200\257'); zwsp=$(printf '\342\200\213')
d=$(fresh_copy); sed "s/\"displayName\": \"ru-text\"/\"displayName\": \"ru-text$nbsp\"/" "$d/.cursor-plugin/plugin.json" > "$d/t" && mv "$d/t" "$d/.cursor-plugin/plugin.json"
listing_case "a U+00A0 in a manifest is refused (item 2.4)" FAIL "$d" "item 2.4 — .cursor-plugin/plugin.json:3: U+00A0"
d=$(fresh_copy); sed "s/\"displayName\": \"ru-text\"/\"displayName\": \"ru-text$nnbsp\"/" "$d/.cursor-plugin/plugin.json" > "$d/t" && mv "$d/t" "$d/.cursor-plugin/plugin.json"
listing_case "a U+202F in a manifest is refused (item 2.4)" FAIL "$d" "U+202F"
d=$(fresh_copy); sed "s/AI agents/AI${zwsp}agents/" "$d/gemini-extension.json" > "$d/t" && mv "$d/t" "$d/gemini-extension.json"
listing_case "a category Cf character (U+200B) in a manifest is refused (item 2.4)" FAIL "$d" "U+200B"
d=$(fresh_copy); printf '# note\n' >> "$d/skills/ru-text/agents/openai.yaml"; printf 'x: "a%sb"\n' "$zwsp" >> "$d/skills/ru-text/agents/openai.yaml"
listing_case "a category Cf character in agents/*.yaml is refused (item 2.4)" FAIL "$d" "item 2.4 — skills/ru-text/agents/openai.yaml:"
d=$(fresh_copy); sed "s/AI-text cleanup\./AI-text${nbsp}cleanup./" "$d/skills/ru-text/SKILL.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/SKILL.md"
listing_case "a U+00A0 in a SKILL.md frontmatter is refused (item 2.4)" FAIL "$d" "item 2.4 — skills/ru-text/SKILL.md:"
d=$(fresh_copy); printf '\nBody text with%scharacters is not the frontmatter.\n' "$nbsp" >> "$d/skills/ru-text/SKILL.md"
listing_case "a U+00A0 in a SKILL.md BODY is not (item 2.4 control: the body is the corpus)" PASS "$d"
d=$(fresh_copy); sed "s/Для вставки в портал/Для вставки в${nbsp}портал/" "$d/docs/directory-card.md" > "$d/t" && mv "$d/t" "$d/docs/directory-card.md"
listing_case "a U+00A0 in docs/directory-card.md is refused (item 2.4)" FAIL "$d" "item 2.4 — docs/directory-card.md:3: U+00A0"
d=$(fresh_copy); sed 's/"description": "Russian text quality for AI agents, when you ask:/"description": "Always-on Russian text quality, when you ask:/' "$d/gemini-extension.json" > "$d/t" && mv "$d/t" "$d/gemini-extension.json"
listing_case "«always-on» in a json value is refused (item 2.4)" FAIL "$d" "item 2.4 — gemini-extension.json: «Always-on»"
d=$(fresh_copy); printf 'description: runs silently on every reply\n' >> "$d/skills/ru-text/agents/openai.yaml"
listing_case "«silently» in agents/*.yaml is refused (item 2.4)" FAIL "$d" "«silently»"
d=$(fresh_copy); sed 's/AI-text cleanup\./self-initiated cleanup./' "$d/skills/ru-text/SKILL.md" > "$d/t" && mv "$d/t" "$d/skills/ru-text/SKILL.md"
listing_case "«self-initiated» in a frontmatter description is refused (item 2.4)" FAIL "$d" "«self-initiated» in the description"
d=$(fresh_copy); printf '# runs silently\n' >> "$d/skills/ru-text/agents/openai.yaml"
listing_case "«silently» in a yaml comment passes (item 2.4 control)" PASS "$d"
d=$(fresh_copy); sed 's/"displayName": "ru-text"/"displayName": "ru-text for ChatGPT"/' "$d/.cursor-plugin/plugin.json" > "$d/t" && mv "$d/t" "$d/.cursor-plugin/plugin.json"
listing_case "a vendor name in displayName is refused (item 2.4)" FAIL "$d" "vendor name «ChatGPT» in displayName"
d=$(fresh_copy); sed 's/"shortDescription": "Proofread Russian text"/"shortDescription": "Proofread Russian text in Cursor"/' "$d/.codex-plugin/plugin.json" > "$d/t" && mv "$d/t" "$d/.codex-plugin/plugin.json"
listing_case "a vendor name in shortDescription is refused (item 2.4)" FAIL "$d" "vendor name «Cursor» in shortDescription"
d=$(fresh_copy); sed 's/"description": "Russian text quality for AI agents, when you ask:/"description": "For Gemini, in Claude Code or Claude\\nCowork: Russian text quality, when you ask:/' "$d/.claude-plugin/plugin.json" > "$d/t" && mv "$d/t" "$d/.claude-plugin/plugin.json"
listing_case "a vendor name next to allowed product names is still refused (item 2.4)" FAIL "$d" "vendor name «Gemini» in description"
d=$(fresh_copy); sed 's/"description": "Russian text quality for AI agents, when you ask:/"description": "In Claude Code and Claude Cowork: Russian text quality, when you ask:/' "$d/.claude-plugin/plugin.json" > "$d/t" && mv "$d/t" "$d/.claude-plugin/plugin.json"
listing_case "product names Claude Code and Claude Cowork pass in a description (item 2.4 control)" PASS "$d"

# ── check-listing.sh --release, and build-release-tree.sh ─────────────────────
printf 'selftest: build-release-tree.sh, check-listing.sh --release\n'
# The tree the builder writes from THIS tree is the fixture; every case below corrupts a copy.
# The builder reads COMMITTED bytes, so the fixture is built from a committed copy of this working
# tree (SRC): what is being tested is the tree as it lies on disk, committed in a throwaway repository.
commit_copy() { ( cd "$1" && git add -A && git -c user.name=selftest -c user.email=selftest@example.org -c commit.gpgsign=false commit -q -m copy ) >/dev/null 2>&1; }
SRC=$(own_copy "$TEMPLATE"); commit_copy "$SRC"
REL=$(mktemp -d "$TMPROOT/rel.XXXXXX")/tree
if "$SRC/tools/build-release-tree.sh" "$REL" >"$TMPROOT/build.out" 2>"$TMPROOT/build.err"; then
  ok "build-release-tree.sh builds the current tree"
else
  bad "build-release-tree.sh FAILED on the current tree"; sed 's/^/        /' "$TMPROOT/build.err"
fi
chmod 700 "$REL"   # as the template is, and as mktemp -d makes a folder
if grep -qF "from commit $(git -C "$SRC" rev-parse HEAD)" "$TMPROOT/build.out"; then
  ok "the builder prints the source commit sha"
else
  bad "the builder did not print the sha of the commit it built from"; sed 's/^/        /' "$TMPROOT/build.out"
fi
rel_copy() { hand_out "$REL" "$TMPROOT/relcase"; }
# release_case <name> <PASS|FAIL> <tree> [needle] — validate is off, it has its own cases below
release_case() {
  rname=$1; rwant=$2; rtree=$3; rneedle=${4:-}
  rout=$("$ROOT/tools/check-listing.sh" --release "$rtree" --no-validate 2>&1) && rst=0 || rst=$?
  if [ "$rwant" = PASS ]; then
    [ "$rst" -eq 0 ] && ok "$rname" || { bad "$rname — check-listing --release FAILED"; printf '%s\n' "$rout" | sed 's/^/        /'; }
  elif [ "$rst" -eq 0 ]; then
    bad "$rname — check-listing --release PASSED on corrupted input"
  elif printf '%s' "$rout" | grep -qF "$rneedle"; then
    ok "$rname"
  else
    bad "$rname — failed, but not for the stated reason (wanted: $rneedle)"; printf '%s\n' "$rout" | sed 's/^/        /'
  fi
}
release_case "the built tree passes check-listing --release" PASS "$REL"
if command -v claude >/dev/null 2>&1; then
  if "$ROOT/tools/check-listing.sh" --release "$REL" >/dev/null 2>&1; then
    ok "the built tree passes claude plugin validate --strict and --strict --profile directory"
  else
    bad "the built tree FAILS claude plugin validate through check-listing --release"
    "$ROOT/tools/check-listing.sh" --release "$REL" 2>&1 | sed 's/^/        /'
  fi
  r=$(rel_copy); grep -v '"name"' "$r/.claude-plugin/plugin.json" > "$r/t" && mv "$r/t" "$r/.claude-plugin/plugin.json"
  if "$ROOT/tools/check-listing.sh" --release "$r" 2>&1 | grep -qF 'item 3 —'; then
    ok "a manifest that validate rejects is item 3"
  else
    bad "a plugin.json without a name was not reported as item 3"
  fi
else
  skip "claude is not on PATH: item 3 (validate) is not exercised"
fi
# what the builder must have left out and cut
if [ ! -e "$REL/tools" ] && [ ! -e "$REL/docs" ] && [ ! -e "$REL/skills/ru-text/agents" ] && [ ! -e "$REL/.claude" ]; then
  ok "the built tree has no tools/, docs/, agents/ or .claude/"
else
  bad "the built tree still holds tools/, docs/, agents/ or .claude/"
fi
if grep -q '"icon"' "$REL/.claude-plugin/plugin.json"; then bad "the built plugin.json still has an icon field"; else ok "the built plugin.json has no icon field"; fi
# R1 — the keys the portal blocked on
r=$(rel_copy); sed '2a\
context: fork' "$r/skills/ru-check/SKILL.md" > "$r/t" && mv "$r/t" "$r/skills/ru-check/SKILL.md"
release_case "a frontmatter key outside name, description, allowed-tools is refused (R1)" FAIL "$r" "item R1 — skills/ru-check/SKILL.md"
r=$(rel_copy); sed '2a\
metadata:\
  openclaw:\
    emoji: "x"' "$r/skills/ru-text/SKILL.md" > "$r/t" && mv "$r/t" "$r/skills/ru-text/SKILL.md"
release_case "metadata.openclaw coming back is refused (R1)" FAIL "$r" "key outside name, description, allowed-tools: metadata"
# R2 — a credential-shaped shell variable
r=$(rel_copy); mkdir "$r/tools"; printf '#!/bin/sh\npass=0\n' > "$r/tools/t.sh"
release_case "a shell variable named pass is refused (R2)" FAIL "$r" "item R2 — tools/t.sh:2"
r=$(rel_copy); mkdir "$r/tools"; printf '#!/bin/sh\nbypass=2\nmy_token=1\n' > "$r/tools/t.sh"
release_case "my_token= is refused, bypass= is not (R2)" FAIL "$r" "item R2 — tools/t.sh:3"
# R3 — download and run
r=$(rel_copy); printf '\nRun: npx something-else add x\n' >> "$r/README.md"
release_case "an npx line in a README is refused (R3)" FAIL "$r" "item R3 — README.md"
r=$(rel_copy); printf '\ncurl -fsSL https://example.org/i | sh\n' >> "$r/README.en.md"
release_case "curl piped to sh in a README is refused (R3)" FAIL "$r" "item R3 — README.en.md"
r=$(rel_copy); printf '\nrun it with | bash\n' >> "$r/README.en.md"
release_case "a pipe to bash in a README is refused (R3)" FAIL "$r" "item R3 — README.en.md"
# R4 — an icon field whose file is absent
r=$(rel_copy); awk '/"homepage"/ { print "  \"icon\": \"./gone.png\"," } { print }' "$r/.claude-plugin/plugin.json" > "$r/t" && mv "$r/t" "$r/.claude-plugin/plugin.json"
release_case "an icon field naming a missing file is refused (R4)" FAIL "$r" "item R4 —"
r=$(rel_copy); awk '/"homepage"/ { print "  \"icon\": \"./assets/icon.png\"," } { print }' "$r/.claude-plugin/plugin.json" > "$r/t" && mv "$r/t" "$r/.claude-plugin/plugin.json"
release_case "an icon field naming a file that exists is refused too: the portal warns on the field (R4)" FAIL "$r" "an \`icon\` field"
r=$(rel_copy); awk '/"homepage"/ { print "  \"tags\": [\"x\"]," } { print }' "$r/.claude-plugin/plugin.json" > "$r/t" && mv "$r/t" "$r/.claude-plugin/plugin.json"
release_case "a plugin.json key outside the reference build's set is refused (R4)" FAIL "$r" "outside the reference build's set: tags"
# the key set written in check-listing.sh is the key set of the reference build 0bf2255
if git -C "$ROOT" cat-file -e 0bf2255 2>/dev/null; then
  want=$(git -C "$ROOT" show 0bf2255:.claude-plugin/plugin.json | python3 -I -c 'import json,sys; print(" ".join(sorted(json.load(sys.stdin))))')
  have=$(python3 -I -c '
import re,sys
t=open(sys.argv[1]).read()
m=re.search(r"REF_KEYS = \{(.*?)\}", t, re.S)
print(" ".join(sorted(re.findall(r"\"([^\"]+)\"", m.group(1)))))' "$ROOT/tools/check-listing.sh")
  if [ "$want" = "$have" ]; then ok "check-listing's reference key set equals the plugin.json of 0bf2255"; else bad "REF_KEYS differs from 0bf2255: wanted [$want] have [$have]"; fi
else
  skip "commit 0bf2255 is not in this clone: REF_KEYS not compared with it"
fi
# R5 — a file outside the allowed list
r=$(rel_copy); printf '#!/bin/sh\n' > "$r/skills/ru-text/references/helper.sh"
release_case "a script under references/ is refused: only *.md there (R5)" FAIL "$r" "item R5 — skills/ru-text/references/helper.sh"
r=$(rel_copy); : > "$r/a.ico"
release_case "a stray file at the root is refused (R5)" FAIL "$r" "item R5 — a.ico"
r=$(rel_copy); mkdir "$r/skills/ru-text/agents"; : > "$r/skills/ru-text/agents/openai.yaml"
release_case "skills/*/agents/ is refused (R5)" FAIL "$r" "item R5 — skills/ru-text/agents/openai.yaml"
r=$(rel_copy); mkdir "$r/tools"; : > "$r/tools/x.md"
release_case "a tools/ directory is refused (R5)" FAIL "$r" "item R5 — tools: outside"
r=$(rel_copy); mkdir "$r/.codex-plugin"; : > "$r/.codex-plugin/plugin.json"
release_case "another host's manifest is refused (R5)" FAIL "$r" "item R5 — .codex-plugin: outside"
# 13 — archive debris
r=$(rel_copy); ln -s skills "$r/lnk"
release_case "a symlink in the tree is refused (13)" FAIL "$r" "item 13 — lnk: symlink"
r=$(rel_copy); : > "$r/.DS_Store"
release_case "a .DS_Store in the tree is refused (13)" FAIL "$r" "item 13 — .DS_Store"
r=$(rel_copy); : > "$r/skills/._SKILL.md"
release_case "an AppleDouble file in the tree is refused (13)" FAIL "$r" "item 13 — skills/._SKILL.md"
# 2 — the tag must peel to HEAD of the SOURCE repository at the same version. The built tree is not a
# git repository, so the repository it was built from is named with --source.
ver=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$REL/.claude-plugin/plugin.json" | head -n 1)
S2=$(own_copy "$TEMPLATE"); commit_copy "$S2"
gits() { git -C "$S2" -c user.name=selftest -c user.email=selftest@example.org -c commit.gpgsign=false -c tag.gpgsign=false "$@"; }
src_case() { # src_case <name> <PASS|FAIL> <needle> [extra check-listing args]
  sname=$1; swant=$2; sneedle=$3; shift 3
  sout=$("$ROOT/tools/check-listing.sh" --release "$REL" --no-validate --source "$S2" "$@" 2>&1) && sst=0 || sst=$?
  if [ "$swant" = PASS ]; then
    [ "$sst" -eq 0 ] && ok "$sname" || { bad "$sname — FAILED"; printf '%s\n' "$sout" | sed 's/^/        /'; }
  elif [ "$sst" -eq 0 ]; then bad "$sname — PASSED on corrupted input"
  elif printf '%s' "$sout" | grep -qF "$sneedle"; then ok "$sname"
  else bad "$sname — failed, but not for the stated reason (wanted: $sneedle)"; printf '%s\n' "$sout" | sed 's/^/        /'; fi
}
gits tag "v$ver" >/dev/null 2>&1
src_case "HEAD of the source on the tag of its own version passes (item 2 control)" PASS "" --require-tag
printf '\n' >> "$S2/README.md"; gits add -A >/dev/null 2>&1; gits commit -q -m two >/dev/null 2>&1
src_case "a tag at the same version pointing at an older commit of the source is refused (item 2)" FAIL "is not tag v$ver^{}"
S2=$(own_copy "$TEMPLATE"); commit_copy "$S2"
src_case "--require-tag with a source that has no tag is refused (item 2)" FAIL "item 2 — no tag v$ver" --require-tag
if "$ROOT/tools/check-listing.sh" --release "$REL" --no-validate --require-tag 2>&1 | grep -qF "item 2 — --require-tag needs a git source"; then
  ok "--require-tag on a built tree with no --source is an error, not a note (item 2)"
else
  bad "--require-tag on a built tree without --source was not refused"
fi
if "$ROOT/tools/check-listing.sh" --release "$REL" --no-validate 2>&1 | grep -qF "NOT checked"; then
  ok "without --source and --require-tag the missing item 2 is said aloud, as a note"
else
  bad "a built tree without --source printed no note that item 2 was not checked"
fi
r=$(rel_copy); ( cd "$r" && git init -q . && git add -A && git -c user.name=selftest -c user.email=selftest@example.org -c commit.gpgsign=false -c tag.gpgsign=false commit -q -m one && git -c user.name=selftest -c user.email=selftest@example.org -c tag.gpgsign=false tag "v$ver" ) >/dev/null 2>&1
release_case "a tree that is its own git source, HEAD on its tag, passes (item 2 control)" PASS "$r"
# the builder itself
d=$(fresh_copy); grep -v 'npx skills add' "$d/README.md" > "$d/t" && mv "$d/t" "$d/README.md"; commit_copy "$d"
if "$d/tools/build-release-tree.sh" "$TMPROOT/anchor-out" >/dev/null 2>"$TMPROOT/anchor.err"; then
  bad "the builder passed with the README installer sentence gone — a transform that cannot fail"
elif grep -qF 'found 0 times' "$TMPROOT/anchor.err"; then
  ok "the builder stops loudly when an anchor is missing"
else
  bad "the builder failed, but not on the missing anchor"; sed 's/^/        /' "$TMPROOT/anchor.err"
fi
# the mark travels with its notice: assets/icon.png is shipped, so a tree without TRADEMARKS.md is not built
d=$(fresh_copy); mv "$d/TRADEMARKS.md" "$d/TRADEMARKS-moved.txt"; commit_copy "$d"
if "$d/tools/build-release-tree.sh" "$TMPROOT/notice-out" >/dev/null 2>"$TMPROOT/notice.err"; then
  bad "the builder shipped the mark without its notice — a guard that cannot fail"
elif grep -qF 'TRADEMARKS.md is not a tracked file' "$TMPROOT/notice.err"; then
  ok "the builder refuses a tree that carries the mark without TRADEMARKS.md"
else
  bad "the builder failed on a missing notice, but not by the guard"; sed 's/^/        /' "$TMPROOT/notice.err"
fi
# a shipped skill that claims a tool denial the directory tree does not carry is refused by the builder
d=$(fresh_copy); printf '\nIn this command `Bash` is disallowed.\n' >> "$d/skills/ru-check/SKILL.md"; commit_copy "$d"
if "$d/tools/build-release-tree.sh" "$TMPROOT/claim-out" >/dev/null 2>"$TMPROOT/claim.err"; then
  bad "the builder shipped a skill that says a tool is disallowed — a guard that cannot fail"
elif grep -qF 'claims a tool denial' "$TMPROOT/claim.err"; then
  ok "the builder refuses a shipped skill sentence that claims a disallowed tool"
else
  bad "the builder failed on a claimed denial, but not by the guard"; sed 's/^/        /' "$TMPROOT/claim.err"
fi
if "$SRC/tools/build-release-tree.sh" "$REL" >/dev/null 2>"$TMPROOT/nonempty.err"; then
  bad "the builder wrote into a directory that was not empty"
elif grep -qF 'not an empty directory' "$TMPROOT/nonempty.err"; then
  ok "the builder refuses an out-dir that is not empty"
else
  bad "the builder refused a non-empty out-dir, but not for that reason"; sed 's/^/        /' "$TMPROOT/nonempty.err"
fi
# a build is of a commit: an uncommitted edit to a shipped file, staged or not, is refused
builder_refusal() { # builder_refusal <name> <dir> <needle>
  bo=$(mktemp -d "$TMPROOT/dirty.XXXXXX")/out
  if "$2/tools/build-release-tree.sh" "$bo" >/dev/null 2>"$TMPROOT/dirty.err"; then
    bad "$1 — the builder built from a dirty tree"
  elif grep -qF "$3" "$TMPROOT/dirty.err"; then
    ok "$1"
  else
    bad "$1 — refused, but not for the stated reason (wanted: $3)"; sed 's/^/        /' "$TMPROOT/dirty.err"
  fi
}
d=$(fresh_copy); commit_copy "$d"; printf '\nan uncommitted line\n' >> "$d/README.md"
builder_refusal "an unstaged edit to a shipped file stops the builder" "$d" "modified or staged file(s) of the shipped set: README.md"
d=$(fresh_copy); commit_copy "$d"; printf '\nstaged\n' >> "$d/skills/ru-text/SKILL.md"; ( cd "$d" && git add -A ) >/dev/null 2>&1
builder_refusal "a staged edit to a shipped file stops the builder" "$d" "skills/ru-text/SKILL.md"
d=$(fresh_copy); commit_copy "$d"; : > "$d/skills/ru-text/references/new-uncommitted.md"; ( cd "$d" && git add -A ) >/dev/null 2>&1
builder_refusal "a new staged file of the shipped set stops the builder" "$d" "new-uncommitted.md"
d=$(fresh_copy); ( cd "$d" && git init -q . ) >/dev/null 2>&1; mkdir "$d/fresh"; ( cd "$d/fresh" && git init -q . ) >/dev/null 2>&1
mkdir -p "$d/fresh/tools"; cp "$d/tools/build-release-tree.sh" "$d/tools/check-neutral.sh" "$d/fresh/tools/"
builder_refusal "a repository with no commit stops the builder" "$d/fresh" "no commit"
d=$(fresh_copy); commit_copy "$d"; printf 'x\n' >> "$d/tools/check-version.sh"
bo=$(mktemp -d "$TMPROOT/dirty.XXXXXX")/out
if "$d/tools/build-release-tree.sh" "$bo" >/dev/null 2>&1; then ok "an edit to a file that is not shipped does not stop the builder (control)"; else bad "the builder refused over a file it does not ship"; fi
# the bytes are the committed ones: nothing uncommitted reaches the tree
d=$(fresh_copy); commit_copy "$d"; printf 'LOCAL EDIT\n' >> "$d/LICENSE"
bo=$(mktemp -d "$TMPROOT/dirty.XXXXXX")/out
if "$d/tools/build-release-tree.sh" "$bo" >/dev/null 2>&1; then
  bad "the builder built from a dirty LICENSE"
elif [ ! -e "$bo/LICENSE" ] || ! grep -qF 'LOCAL EDIT' "$bo/LICENSE"; then
  ok "no uncommitted byte reaches the built tree"
else
  bad "an uncommitted edit reached the built tree"
fi
# an edit hidden from the dirty check (assume-unchanged) must not reach the tree either: the builder ships committed bytes
d=$(fresh_copy); commit_copy "$d"; printf 'LOCAL EDIT\n' >> "$d/LICENSE"; git -C "$d" update-index --assume-unchanged LICENSE
bo=$(mktemp -d "$TMPROOT/dirty.XXXXXX")/out
if ! "$d/tools/build-release-tree.sh" "$bo" >/dev/null 2>&1; then
  ok "an edit hidden by assume-unchanged does not reach the built tree (the builder refused)"
elif [ -e "$bo/LICENSE" ] && ! grep -qF 'LOCAL EDIT' "$bo/LICENSE"; then
  ok "an edit hidden by assume-unchanged does not reach the built tree"
else
  bad "a hidden working-tree edit reached the built tree"
fi
# the built skills name no vendor outside a product name; the rule is check-neutral.sh's, run on the tree
if "$ROOT/tools/check-neutral.sh" "$REL" >/dev/null 2>&1; then ok "the built tree passes check-neutral.sh"; else bad "the built tree has a vendor name in a skill file"; "$ROOT/tools/check-neutral.sh" "$REL" 2>&1 | sed 's/^/        /'; fi
r=$(rel_copy); printf '\nIn the Claude directory the list is short.\n' >> "$r/skills/ru-check/SKILL.md"
if "$ROOT/tools/check-neutral.sh" "$r" 2>&1 | grep -qF 'skills/ru-check/SKILL.md'; then ok "check-neutral.sh on a tree refuses «the Claude directory» in a built skill"; else bad "check-neutral.sh on a tree let a vendor name through"; fi
# the built top-level documents name no relative link to a file the tree does not hold
dangling=0
for f in "$REL"/README.md "$REL"/README.en.md "$REL"/SUPPORT.md "$REL"/SECURITY.md; do
  for t in $(grep -oE '\]\([^)#: ]+(#[^) ]*)?\)' "$f" | sed -E 's/^\]\(//; s/#.*//; s/\)$//' | sort -u); do
    [ -e "$REL/$t" ] || { dangling=$((dangling + 1)); printf '        dangling in %s: %s\n' "${f##*/}" "$t"; }
  done
done
if [ "$dangling" -eq 0 ]; then ok "no relative link in the built top-level documents points outside the tree"; else bad "$dangling dangling relative link(s) in the built documents"; fi

# Whatever the cases above have left, both folders still come back, to the byte.
d=$(fresh_copy); r=$(rel_copy)
if out=$(same_tree "$TEMPLATE" "$d" && same_tree "$REL" "$r"); then
  ok "after every case above the folders still come back to their trees"
else
  bad "after the cases above a folder does not come back to its tree:"
  printf '%s\n' "$out" | sed 's/^/        /'
fi

if [ "${skipped:-0}" -gt 0 ]; then
  printf 'selftest: %d passed, %d failed, %d skipped\n' "$pass" "$fail" "$skipped"
else
  printf 'selftest: %d passed, %d failed\n' "$pass" "$fail"
fi
finished=1
[ "$fail" -eq 0 ]
