#!/bin/sh
# build-release-tree.sh — the clean tree the Claude directory is given, built from this one.
#
#     tools/build-release-tree.sh <out-dir>      (out-dir must not exist or must be empty)
#
# Why it exists. The directory portal refused every version from 2.10.10 on «Files outside the
# allowed list» and «Frontmatter keys outside the allowed list» (both: accepted only from verified
# organisations) and on a variable called `pass` in a test script. `claude plugin validate
# --strict --profile directory` returned 0 on the same tree: it does not see those rules
# (KARTA «Пакет К», arbiter's check of 07.12.2026). The first clean build, 0bf2255 on branch
# `directory`, was made by hand. A build made by hand has to be remembered at every release, and
# one forgotten edit is a blocked version, so this script is that hand: everything 0bf2255 did
# that is a transform of the current tree, written down and run.
#
# What it does, from the COMMITTED files of this tree (HEAD, not the working tree):
#   - refuses to run when any file it would ship is modified or staged (a build from «the
#     tree as it lies on disk» is not reproducible from any commit), copies the committed bytes
#     (`git show HEAD:<path>`) and prints the source commit sha, so the sha of a published
#     build can be written down;
#   - copies only the allowed set: skills/<n>/SKILL.md and skills/<n>/references/**, the two
#     files of .claude-plugin/, README.md, README.en.md, LICENSE, PRIVACY_POLICY*.md, TERMS*.md,
#     SECURITY.md, SUPPORT.md, TRADEMARKS*.md (the notice must travel with the mark in assets/icon.png) and assets/icon.png (under references/ only *.md). No skills/*/agents/ (other hosts' metadata), no tools/, docs/,
#     other assets, manifests of other hosts, symlink, hooks;
#   - cuts every skill's frontmatter to `name, description, allowed-tools` (allowed-tools as a
#     space-separated string, as in 0bf2255) and removes metadata.openclaw with the rest;
#   - gives ru-check and ru-score the in-text read-only contract 0bf2255 used where the full build
#     says `disallowed-tools` — the tool denial is not shipped, so the text must not claim it;
#   - removes the `icon` field from .claude-plugin/plugin.json (the portal lists it as a field of
#     another tool's manifest) but KEEPS assets/icon.png, as 0bf2255 did: without the field the
#     validator looks for the icon by convention, and a tree with no icon file at all fails
#     `validate --strict --profile directory` with ICON_MISSING (measured 07.12.2026);
#   - rewrites the READMEs: relative links to files that are not in the tree become absolute
#     links to the same file on main, and the `npx` installer sentence becomes a link.
# What it does NOT do: bump the version, edit the prose of the READMEs about always-on typography
# (that is step 2.6), tag, commit or publish. WHERE the tree is published is the director's
# question; this script only writes <out-dir>.
#
# Every transform names its anchor and stops if the anchor is missing or appears twice: a quiet
# no-op is how a transform stops working after the source text changes.
#
# Verify the result with tools/check-listing.sh --release <out-dir> --source . and
# `claude plugin validate <out-dir> --strict --profile directory`; tools/selftest.sh does both.

set -eu
export LC_ALL=C

[ $# -eq 1 ] || { echo "usage: tools/build-release-tree.sh <out-dir>" >&2; exit 2; }
out=$1
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"

if [ -e "$out" ]; then
  [ -d "$out" ] && [ -z "$(ls -A "$out")" ] || { echo "build-release-tree: $out exists and is not an empty directory" >&2; exit 1; }
fi
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
case $out/ in "$root"/*) echo "build-release-tree: out-dir must be outside the repository" >&2; exit 1 ;; esac

python3 -I - "$root" "$out" <<'PY'
import json, os, re, shutil, subprocess, sys

root, out = sys.argv[1:3]
os.chdir(root)
RAW = "https://github.com/talkstream/ru-text/blob/main/"

def die(msg): sys.exit(f"build-release-tree: {msg}")

def once(s, old, new, where):
    n = s.count(old)
    if n != 1: die(f"{where}: anchor found {n} times, expected 1: {old[:70]!r}")
    return s.replace(old, new)

def git(*a): return subprocess.run(["git", *a], capture_output=True, check=True).stdout
try: head = git("rev-parse", "--verify", "HEAD").decode().strip()
except subprocess.CalledProcessError: die("this tree has no commit (HEAD): the build is made from committed bytes")
# (mode, path) of every committed file; 120000 is a symlink and is never shipped
tree = []
for e in git("ls-tree", "-r", "-z", "HEAD").decode().split("\0"):
    if e: meta, path = e.split("\t", 1); tree.append((meta.split()[0], path))
tracked = [p for _, p in tree]
modes = dict((p, m) for m, p in tree)
ALLOWED = [r"skills/[^/]+/SKILL\.md", r"skills/[^/]+/references/.+\.md", r"\.claude-plugin/(plugin|marketplace)\.json",
           r"README(\.en)?\.md", r"LICENSE", r"PRIVACY_POLICY[^/]*\.md", r"TERMS[^/]*\.md", r"SECURITY\.md", r"SUPPORT\.md", r"TRADEMARKS(\.ru)?\.md", r"assets/icon\.png"]
shipped_name = lambda p: any(re.fullmatch(a, p) for a in ALLOWED)
keep = [p for p in tracked if shipped_name(p) and modes[p] != "120000"]
# a modified or staged file of the shipped set (renames list both paths); untracked files are not shipped
dirty = []
fields = git("status", "--porcelain", "-z", "--untracked-files=no").decode().split("\0")
i = 0
while i < len(fields):
    f = fields[i]; i += 1
    if len(f) < 4: continue
    paths = [f[3:]]
    if f[0] in "RC": paths.append(fields[i]); i += 1
    dirty += [p for p in paths if shipped_name(p)]
if dirty: die("refusing to build: modified or staged file(s) of the shipped set: " + ", ".join(sorted(set(dirty))) + " — commit them first")
for need in ("LICENSE", "README.md", "TRADEMARKS.md", "TRADEMARKS.ru.md", "assets/icon.png", ".claude-plugin/plugin.json", "skills/ru-text/SKILL.md", "skills/ru-check/SKILL.md", "skills/ru-score/SKILL.md"):
    if need not in keep: die(f"{need} is not a tracked file of this tree")
for p in keep:
    os.makedirs(os.path.join(out, os.path.dirname(p)), exist_ok=True)
    with open(os.path.join(out, p), "wb") as fh: fh.write(git("show", f"HEAD:{p}"))

def rd(p): return open(os.path.join(out, p), encoding="utf-8").read()
def wr(p, s): open(os.path.join(out, p), "w", encoding="utf-8").write(s)

# ── skills: frontmatter and the read-only paragraphs ────────────────────────────────
def cut_frontmatter(p):
    s = rd(p)
    if not s.startswith("---\n"): die(f"{p}: line 1 is not ---")
    end = s.find("\n---\n", 4)
    if end < 0: die(f"{p}: frontmatter is not closed")
    blocks, cur = {}, None
    for l in s[4:end].split("\n"):
        m = re.match(r"^([^\s#][^:]*):", l)
        if m: cur = m.group(1); blocks[cur] = [l]
        elif cur: blocks[cur].append(l)
    for k in ("name", "description"):
        if k not in blocks: die(f"{p}: frontmatter has no {k}")
    kept = []
    for k in ("name", "description", "allowed-tools"):
        if k in blocks:
            b = blocks[k]
            if k == "allowed-tools":
                b = ["allowed-tools: " + " ".join(re.split(r"[,\s]+", b[0].split(":", 1)[1].strip()))]
            kept += b
    wr(p, "---\n" + "\n".join(kept) + s[end:])

for p in (q for q in keep if re.fullmatch(r"skills/[^/]+/SKILL\.md", q)):
    cut_frontmatter(p)

SHELL_OLD = ("`Bash` is on its `disallowed-tools`\n  list, and a host that does not implement that field can still refuse a shell call and show\n"
             "  the reader a permission error before the search finds the corpus anyway. Such a call buys\n  nothing.")
SHELL_NEW = ("do not call `Bash` or any shell; a shell call\n  buys nothing and can show the reader a permission error before the search finds the corpus.")
CONTRACT = ("In this build the contract is an instruction, not a tool denial: this directory build accepts a short list of skill "
            "settings, so the tool-denial list of the full build is not shipped here. `allowed-tools` pre-approves `Read`, `Grep` and "
            "`Glob`; it does not restrict anything else. Use only those three. Never call a file writer (`Write`, `Edit`, "
            "`NotebookEdit`) or a command runner (`Bash`, `PowerShell`, `Monitor`), and never delegate the %s to a subagent that can write.")

def between(s, start, end, new, where):
    """Replace from the line starting with `start` through the END of the line starting with `end`."""
    i = s.find(start)
    if i < 0 or s.count(start) != 1: die(f"{where}: start anchor found {s.count(start)} times: {start[:60]!r}")
    j = s.find(end, i)
    if j < 0 or s.count(end) != 1: die(f"{where}: end anchor found {s.count(end)} times: {end[:60]!r}")
    k = s.find("\n", j)
    return s[:i] + new + s[k:]

p = "skills/ru-check/SKILL.md"
s = rd(p)  # its shell sentence is already tree-neutral («does not call Bash»): no transform
s = between(s, "How this is enforced depends on the host", "Four limits, stated plainly.", CONTRACT % "check", p)
wr(p, s)
p = "skills/ru-score/SKILL.md"
s = once(rd(p), SHELL_OLD, SHELL_NEW, p)
s = between(s, "In Claude Code this is hardened by `disallowed-tools`", "Four limits, stated plainly.", CONTRACT % "scoring", p)
wr(p, s)
for p in ("skills/ru-check/SKILL.md", "skills/ru-score/SKILL.md", "skills/ru-text/SKILL.md"):
    if "disallowed-tools" in rd(p): die(f"{p}: still names disallowed-tools after the transform")
# A shipped skill must not claim a tool denial that this tree does not carry. The pattern below
# catches the wordings that have been used or are likely (disallow…, denied, is/are forbidden or
# blocked); it is not exhaustive: «unavailable» or «removed from the pool» pass, because the same
# words state host facts elsewhere in the skills. Review the shipped text when a new wording appears.
CLAIM = re.compile(r"disallow|\bdenied\b|\b(?:is|are) (?:forbidden|blocked)\b", re.I)
for p in (q for q in keep if re.fullmatch(r"skills/[^/]+/SKILL\.md", q)):
    for n, l in enumerate(rd(p).split("\n"), 1):
        m = CLAIM.search(l)
        if m: die(f"{p}:{n}: claims a tool denial the directory tree does not ship («{m.group(0)}»): {l.strip()[:80]}")

# ── plugin.json: no `icon` ───────────────────────────────────────────────────────────
p = ".claude-plugin/plugin.json"
s = rd(p)
s, n = re.subn(r'^[ \t]*"icon"[ \t]*:[^\n]*,\n', "", s, flags=re.M)
if n != 1: die(f"{p}: expected one `\"icon\": ...,` line, removed {n}")
if "icon" in json.loads(s): die(f"{p}: icon is still there")
wr(p, s)

# ── READMEs: absolute links to what is not shipped, no `npx` ────────────────────────
shipped = set(keep)
LINK = re.compile(r"\]\((?![a-z]+:|#)([^)#\s]+)(#[^)\s]*)?\)")
def absolutise(m):
    path = os.path.normpath(m.group(1))
    return m.group(0) if path in shipped else f"]({RAW}{path}{m.group(2) or ''})"
NPX = {
    "README.md": ("npx skills add",
                  "Установщики одной командой в терминале описаны в [INSTALL.md](INSTALL.md#одной-командой); они ставят полную сборку из основной ветки."),
    "README.en.md": ("npx skills add",
                     "The one-command installers are described in [INSTALL.en.md](INSTALL.en.md#one-command); they install the full build from the main branch."),
}
for p in [q for q in keep if q.endswith(".md") and "/" not in q]:
    s = rd(p)
    if p in NPX:
        lead, repl = NPX[p]
        lines = s.split("\n")
        hit = [i for i, l in enumerate(lines) if lead in l]
        if len(hit) != 1: die(f"{p}: the installer sentence containing {lead!r} found {len(hit)} times, expected 1")
        lines[hit[0]] = repl
        s = "\n".join(lines)
    wr(p, LINK.sub(absolutise, s))
print(f"build-release-tree: {len(keep)} files written to {out}, from commit {head}")
PY

# No vendor name in the text of the built skills outside a product name (check-neutral.sh's rule,
# run on the output: a transform above can write a name that the source never had).
"$root/tools/check-neutral.sh" "$out"
