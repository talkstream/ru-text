#!/bin/sh
# check-listing.sh — what the catalogues look at before they look at the product.
#
#     tools/check-listing.sh                    items 1, 4-12 and 2.4 of the pre-submission checklist, this repo
#     tools/check-listing.sh --release [tree] [--source <repo>] [--require-tag] [--no-validate]
#                                               items 2, 3, 13 plus the causes the Claude directory
#                                               portal actually blocked versions on, against a
#                                               release tree (a directory, default .); item 2 reads
#                                               the git repository the tree was built from. It proves
#                                               the tag sits on that repository's HEAD, not that the
#                                               tree was built from that HEAD: the builder prints the
#                                               commit it built from, and the tree carries no record
#                                               of it, so build and check from one unmoved HEAD
#
# Why it exists. Every catalogue ru-text is submitted to has its own list of things that hold or
# block a version, and for months those lists lived in a runbook and in someone's memory
# (~/.claude/runbooks/plugin-marketplaces.md §5, «Чек-лист перед подачей»; the item numbers
# below are that list's). A list that nothing runs is how 2.10.10..2.10.x sat «Needs changes»
# in the Claude portal: `claude plugin validate --strict --profile directory` returned 0 on the
# very tree the portal blocked — validate does not see «Frontmatter keys outside the allowed
# list», «Files outside the allowed list», or a variable called `pass` that the portal reads as
# a credential forwarded to a server. This file is that list, run by the machine, with a red
# case for every check in tools/selftest.sh: a check that cannot go red is not a check.
#
# DEFAULT MODE (in gates.sh and CI), over the tracked files of this repository:
#   1  one version in every manifest                    (equality; «higher than published» needs
#                                                         the network and is check-version.sh 1a)
#   4  no \U.. \u.. \x.. escape in skill frontmatter, `---` is line 1
#   5  frontmatter keys: the six every host accepts, space-separated allowed-tools, metadata
#      values that are not bare numbers, booleans or null (one nested level is allowed: the
#      runbook's text says so, its red case says otherwise, and OpenClaw needs metadata.openclaw) — for the skills that are not declared Claude-Code-only (CC_ONLY below)
#   6  skill `name`: kebab-case, <= 64, equals the folder name
#   7  OpenAI listing fields and lengths (runbook §5.1, ported as is)
#   8  icons the manifests name: exist, square, 48..4096 px, <= 5 MiB
#   9  paths in manifests are relative, no `..`, no absolute
#   10 composition: <= 512 files, no non-image file over 256 KiB, no .ico/.pdf/.zip/.avif/...,
#      no root package.json next to a lockfile
#   11 README has >= 40 words outside code blocks, LICENSE present
#   12 no secret-shaped string in any file, tracked or not (git grep --untracked)
#   2.4 (step 2.4 of the plan of 3.0) over every tracked `*.json`, every `skills/*/agents/*.yaml` and
#      the frontmatter of every skills/*/SKILL.md and all of docs/directory-card.md (the texts pasted
#      into the portal): no U+00A0, U+202F or other Unicode category Cf
#      character; no `always-on`, `silently`, `self-initiated` (case-insensitive) in a json string
#      value, a non-comment yaml line or a frontmatter `description`; and in the fields `name`,
#      `displayName`, `description`, `shortDescription`, `longDescription` of the host manifests no
#      vendor name from the VENDORS line of tools/check-neutral.sh, outside the product names
#      that script allows (Claude Code, Claude Cowork, Claude Desktop). NOT checked: icon names, the
#      OG image, the README, the skill bodies (those are check-neutral.sh and check-typography.sh).
#
# RELEASE MODE, against the tree that is to be submitted (the output of tools/build-release-tree.sh,
# or a checkout):
#   2  the version's tag, if it exists, peels to HEAD of the SOURCE repository (--source <repo>; a
#      tree that is itself a git repository is its own source; a built tree is not one, so pass
#      the repository it was built from). A re-tagged or moved HEAD at the same version ships
#      different bytes under one number. --require-tag also demands that the tag exists (a main
#      release; a directory build carries none, CLAUDE.md «Git») and is an ERROR, not a note,
#      when there is no git source to look it up in
#   3  (skipped by --no-validate; the selftest uses it for the cases that are about something else)
#      `claude plugin validate <tree> --strict` and `--profile directory` (and ./skills), when the
#      claude CLI is on PATH; absent, a loud note and no verdict — the exit code of this script then
#      says nothing about validate
#   13 no symlink, `__MACOSX`, `.DS_Store`, `._*`; <= 5000 entries; <= 100 MB
#   and the causes the portal blocked on (arbiter's correction 1, 07.12.2026):
#   R1 skill frontmatter keys outside `name, description, allowed-tools` (other keys: Verified
#      organisations only)
#   R2 a shell variable named like a credential (pass, password, token, secret...) in a shell file
#   R3 «download and run» in a README: `npx `, `uvx `, `curl ... | sh`, `| bash`
#   R4 an `icon` field in .claude-plugin/plugin.json (the portal warned on the field itself), and
#      any top-level key of .claude-plugin/plugin.json outside the key set of the reference build
#      0bf2255 (the portal's «4 unknown fields» warning is inside that set: not caught, see R4)
#   R5 a file outside the allowed list: skills/<n>/SKILL.md and skills/<n>/references/*.md,
#      .claude-plugin/{plugin,marketplace}.json, README.md, README.en.md, LICENSE,
#      PRIVACY_POLICY*.md, TERMS*.md, SECURITY.md, SUPPORT.md, TRADEMARKS*.md, assets/icon.png (the validator's
#      conventional icon path: with no icon file at all `validate --strict --profile directory`
#      fails ICON_MISSING, measured 07.12.2026)
#
# NOT here, said so a green line is not read as more than it is: item 14 (the page hashes of
# runbook §4.1) is a network read of other people's pages and stays a manual step, as does item 15
# (the director's own steps). Item 8's 50 KB limit for awesome-codex-plugins is check-assets.sh.
#
# Method. The line-oriented checks are plain Python (python3, which gates.sh already requires)
# rather than awk: the runbook's awk used `{8}` repetitions that mawk, the default awk on the CI
# runner, does not all honour. Output: one line per finding, «check-listing: item N — ...».

set -eu
export LC_ALL=C

mode=default
tree=
require_tag=0
validate=1
source_arg=
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
while [ $# -gt 0 ]; do
  case $1 in
    --release) mode=release ;;
    --source) [ $# -ge 2 ] || { echo "check-listing: --source needs a repository" >&2; exit 2; }; source_arg=$2; shift ;;
    --require-tag) require_tag=1 ;;
    --no-validate) validate=0 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    -*) echo "check-listing: unknown option $1" >&2; exit 2 ;;
    *) tree=$1 ;;
  esac
  shift
done
if [ "$mode" = default ]; then
  [ -z "$tree" ] && [ -z "$source_arg" ] || { echo "check-listing: a tree argument and --source need --release" >&2; exit 2; }
  tree=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
else
  tree=${tree:-.}
  [ -d "$tree" ] || { echo "check-listing: not a directory: $tree" >&2; exit 2; }
  tree=$(CDPATH= cd -- "$tree" && pwd)
fi
src=
if [ -n "$source_arg" ]; then
  [ -d "$source_arg" ] || { echo "check-listing: --source is not a directory: $source_arg" >&2; exit 2; }
  src=$(CDPATH= cd -- "$source_arg" && pwd)
fi
cd "$tree"
[ -n "$src" ] || { [ "$mode" = release ] && [ -e .git ] && src=$tree || true; }

# The vendor names are check-neutral.sh's list, read from it: a second copy would drift.
VENDORS=$(sed -n "s/^VENDORS='\(.*\)'\$/\1/p" "$here/check-neutral.sh" 2>/dev/null || true)
[ -n "$VENDORS" ] || [ "$mode" != default ] || { echo "check-listing: no VENDORS line in tools/check-neutral.sh" >&2; exit 2; }

findings=$(mktemp "${TMPDIR:-/tmp}/check-listing.XXXXXX")
trap 'rm -f "$findings"' EXIT INT TERM
finding() { printf 'check-listing: item %s\n' "$1" >> "$findings"; }

# ── the line-oriented checks ────────────────────────────────────────────────────────
python3 -I - "$mode" "$tree" "$VENDORS" >> "$findings" <<'PY'
import json, os, re, subprocess, sys, unicodedata

mode, root, VENDORS = sys.argv[1], sys.argv[2], sys.argv[3]
os.chdir(root)
out = []
def bad(item, msg): out.append(f"check-listing: item {item} — {msg}")

def files():
    if os.path.exists(".git"):
        r = subprocess.run(["git", "ls-files", "-z"], capture_output=True, check=True)
        return sorted(p for p in r.stdout.decode("utf-8", "replace").split("\0") if p)
    acc = []
    for d, dirs, fs in os.walk(".", followlinks=False):
        dirs[:] = [x for x in dirs if x != ".git"]
        acc += [os.path.relpath(os.path.join(d, f), ".") for f in fs]
        acc += [os.path.relpath(os.path.join(d, x), ".") for x in dirs if os.path.islink(os.path.join(d, x))]
    return sorted(acc)

def text(p):
    with open(p, encoding="utf-8", errors="replace") as fh: return fh.read()

def frontmatter(p):
    """(first line ok, [(lineno, line)] of the block) — the block ends at the next `---`."""
    ls = text(p).split("\n")
    if not ls or ls[0] != "---": return False, []
    fm = []
    for n, l in enumerate(ls[1:], 2):
        if re.match(r"^---[ \t]*$", l): break
        fm.append((n, l))
    return True, fm

ALL = files()
SKILLS = [p for p in ALL if re.fullmatch(r"skills/[^/]+/SKILL\.md", p)]
# Skills declared Claude-Code-only: they use disallowed-tools, context, model, effort,
# user-invocable, which no other host reads (CLAUDE.md, «Outside Claude Code the frontmatter
# accepts exactly six keys»). Item 5 is for the cross-platform skill; the portal's stricter
# list for THESE two is release mode R1. Closed list, written here on purpose.
CC_ONLY = {"ru-check", "ru-score"}
MANIFESTS = [".claude-plugin/plugin.json", ".claude-plugin/marketplace.json", "plugin.json",
             ".codex-plugin/plugin.json", ".cursor-plugin/plugin.json", "openclaw.plugin.json",
             "gemini-extension.json"]

if mode == "default":
    # 1 — one version everywhere
    seen = {}
    for m in MANIFESTS:
        if os.path.exists(m):
            for v in re.findall(r'"version"[ \t]*:[ \t]*"([^"]*)"', text(m)):
                seen.setdefault(v, []).append(m)
    if len(seen) > 1:
        bad(1, "more than one version across the manifests: " + "; ".join(f"{v} in {', '.join(sorted(set(ms)))}" for v, ms in sorted(seen.items())))
    elif not seen:
        bad(1, "no version field found in any manifest")

    for p in SKILLS:
        name = p.split("/")[1]
        ok, fm = frontmatter(p)
        # 4
        if not ok:
            bad(4, f"{p}: line 1 is not ---"); continue
        for n, l in fm:
            if re.search(r"\\(U[0-9A-Fa-f]{8}|u[0-9A-Fa-f]{4}|x[0-9A-Fa-f]{2})", l):
                bad(4, f"{p}:{n}: escape in frontmatter: {l.strip()}")
        # 5
        if name not in CC_ONLY:
            meta = False
            for n, l in fm:
                m = re.match(r"^([^\s#][^:]*):", l)
                if m:
                    k = m.group(1); meta = (k == "metadata")
                    if k not in ("name", "description", "license", "compatibility", "metadata", "allowed-tools"):
                        bad(5, f"{p}:{n}: key outside the six: {k}")
                    if k == "allowed-tools" and re.search(r"(,|^allowed-tools:[ \t]*(\[|$))", l):
                        bad(5, f"{p}:{n}: allowed-tools must be a space-separated string: {l.strip()}")
                elif meta and re.match(r"^[ \t]+[^:]+:[ \t]*(-?[0-9.]+[ \t]*$|(true|false|null|~)[ \t]*$)", l):
                    bad(5, f"{p}:{n}: metadata value must be a quoted string: {l.strip()}")
        # 6
        nm = next((re.sub(r"[\"']", "", re.sub(r"^name:[ \t]*", "", l)).strip() for n, l in fm if l.startswith("name:")), "")
        if not (nm == name and len(nm) <= 64 and re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", nm)):
            bad(6, f"{p}: name='{nm}' folder='{name}'")

    # 7 — OpenAI listing fields (runbook §5.1)
    CATS = {"Productivity", "Creativity", "Developer Tools", "Business & Operations", "Data & Analytics", "Communication", "Education & Research", "Security", "Finance", "Healthcare", "Travel", "Entertainment", "Other"}
    REQ = {"displayName": 30, "shortDescription": 30, "longDescription": 4000, "developerName": 80, "category": 64}
    def ntext(v): return isinstance(v, str) and v.strip() != ""
    for p in SKILLS:
        m = re.search(r"^description:[ \t]*(.*(?:\n[ \t]+.*)*)", text(p).split("\n---", 1)[0], re.M)
        n = len(re.sub(r"\s+", " ", m.group(1)).strip().strip("\"'>|").strip()) if m else 0
        if not 1 <= n <= 1024: bad(7, f"{p}: description length {n}")
    for p in (".codex-plugin/plugin.json", "plugin.json"):
        if not os.path.exists(p): continue
        try: j = json.loads(text(p))
        except ValueError as e: bad(7, f"{p}: invalid JSON: {e}"); continue
        codex = p.endswith(".codex-plugin/plugin.json")
        x0 = j.get("extensions"); x0 = x0.get("com.openai") if isinstance(x0, dict) else None
        i = j.get("interface") or (x0.get("interface") if isinstance(x0, dict) else None)
        if codex:
            for k in ("name", "version", "description"):
                if not ntext(j.get(k)): bad(7, f"{p}: {k} missing or empty")
            if not isinstance(j.get("author"), dict): bad(7, f"{p}: author object missing")
            if len(str(j.get("description", ""))) > 1024: bad(7, f"{p}: description > 1024")
        elif i is None: continue
        if not isinstance(i, dict): bad(7, f"{p}: interface object missing"); continue
        for k, v in REQ.items():
            if not ntext(i.get(k)): bad(7, f"{p}: interface.{k} missing or empty (required)")
            elif len(i[k]) > v: bad(7, f"{p}: {k} {len(i[k])} > {v}")
        if ntext(i.get("category")) and i["category"] not in CATS: bad(7, f"{p}: category {i['category']!r} not one of 13")
        c, d = i.get("capabilities"), i.get("defaultPrompt", [])
        if c is None and codex: bad(7, f"{p}: interface.capabilities missing (required for Codex; [] is valid)")
        elif c is not None and (not isinstance(c, list) or not all(ntext(x) for x in c)): bad(7, f"{p}: capabilities must be a list of non-empty strings")
        elif c and (len(c) > 20 or any(len(x) > 120 for x in c)): bad(7, f"{p}: capabilities >20 or item >120")
        d = [d] if isinstance(d, str) else d
        if not isinstance(d, list) or not all(ntext(x) for x in d) or len(d) > 3 or any(len(x) > 128 for x in d):
            bad(7, f"{p}: defaultPrompt must be up to 3 non-empty strings of up to 128")
        for k in ("logo", "composerIcon") if codex else ():
            v = i.get(k)
            if not ntext(v) or not v.startswith("./"): bad(7, f"{p}: interface.{k} missing or not ./-relative")
            elif not os.path.isfile(v): bad(7, f"{p}: interface.{k} file not found: {v}")
        # extensions.com.openai.publication — release notes and translated listing text. Read on
        # 09.12.2026 from developers.openai.com/plugins/deploy/submission.md («Configure onboarding,
        # review, and publication», «Translate listing text»): release_notes is a string, and an
        # empty one CLEARS the saved notes; a translation's subtitle is one line of up to 30
        # characters, its description up to 4000 with \n allowed; tabs and other control
        # characters are rejected. Limits apply to the exact text, spaces included. «Control
        # characters» is read as C0 and C1 both; which ones the vendor rejects is not listed.
        exts = j.get("extensions")
        ext = exts.get("com.openai") if isinstance(exts, dict) else None
        if exts is not None and not isinstance(exts, dict):
            bad(7, f"{p}: extensions is not an object")
        elif ext is not None and not isinstance(ext, dict):
            bad(7, f"{p}: extensions.com.openai is not an object")
        pub = ext.get("publication") if isinstance(ext, dict) else None
        if pub is not None and not isinstance(pub, dict):
            bad(7, f"{p}: extensions.com.openai.publication is not an object")
        elif pub:
            CTRL = re.compile(r"[\x00-\x09\x0b-\x1f\x7f-\x9f]")
            BREAK = re.compile(r"[\n\u2028\u2029\x85]")
            rn = pub.get("release_notes")
            if rn is not None and (not ntext(rn) or CTRL.search(rn)):
                bad(7, f"{p}: publication.release_notes must be non-empty text without control characters (an empty string clears the saved notes)")
            tr = pub.get("translations")
            if tr is not None and not isinstance(tr, dict):
                bad(7, f"{p}: publication.translations is not an object")
            for loc, t in (tr.items() if isinstance(tr, dict) else ()):
                if not re.fullmatch(r"[a-z]{2,3}(-[A-Za-z0-9]{2,8})*", loc):
                    bad(7, f"{p}: publication.translations key {loc!r} is not a locale such as ru-RU")
                if not isinstance(t, dict):
                    bad(7, f"{p}: publication.translations.{loc} is not an object"); continue
                st, ds = t.get("subtitle"), t.get("description")
                if st is not None and (not ntext(st) or len(st) > 30 or BREAK.search(st) or CTRL.search(st)):
                    bad(7, f"{p}: publication.translations.{loc}.subtitle must be one line of 1..30 characters ({len(st) if isinstance(st, str) else type(st).__name__})")
                if ds is not None and (not ntext(ds) or len(ds) > 4000 or CTRL.search(ds)):
                    bad(7, f"{p}: publication.translations.{loc}.description must be 1..4000 characters, \\n the only control character ({len(ds) if isinstance(ds, str) else type(ds).__name__})")

    # 8 — icons the manifests name (check-assets.sh holds the 50 KB limit and base paths)
    def icons(node, acc):
        if isinstance(node, dict):
            for k, v in node.items():
                if k in ("icon", "logo", "composerIcon") and isinstance(v, str): acc.append(v)
                else: icons(v, acc)
        elif isinstance(node, list):
            for v in node: icons(v, acc)
    for m in MANIFESTS:
        if not os.path.exists(m): continue
        try: j = json.loads(text(m))
        except ValueError: continue
        names = []; icons(j, names)
        for v in names:
            if re.match(r"[a-z]+://", v): continue
            f = os.path.normpath(v)
            if not os.path.isfile(f): bad(8, f"{m}: image not found: {v}"); continue
            if os.path.getsize(f) > 5 * 1024 * 1024: bad(8, f"{f}: larger than 5 MiB")
            with open(f, "rb") as fh: head = fh.read(24)
            if head[:8] == b"\x89PNG\r\n\x1a\n":
                w, h = int.from_bytes(head[16:20], "big"), int.from_bytes(head[20:24], "big")
                if w != h: bad(8, f"{f}: not square ({w}x{h})")
                elif not 48 <= w <= 4096: bad(8, f"{f}: {w}x{h} outside 48..4096")

    # 9 — manifest paths are relative
    for m in (".claude-plugin/plugin.json", ".claude-plugin/marketplace.json", "plugin.json", ".codex-plugin/plugin.json", ".cursor-plugin/plugin.json"):
        if os.path.exists(m):
            for n, l in enumerate(text(m).split("\n"), 1):
                if re.search(r'"(\.\./|/|~)|"[^":]*/\.\./', l): bad(9, f"{m}:{n}: non-relative path: {l.strip()}")

    # 10 — composition for the Anthropic portal
    if len(ALL) > 512: bad(10, f"more than 512 files ({len(ALL)})")
    for f in ALL:
        if os.path.isfile(f) and os.path.getsize(f) > 262144 and not re.search(r"\.(png|jpe?g|gif|webp|woff2?|ttf|otf)$", f, re.I):
            bad(10, f"{f}: {os.path.getsize(f)} bytes, a non-image over 256 KiB is held for a reviewer")
        if re.search(r"\.(ico|pdf|zip|avif|mp4|gz|tar|wasm)$", f, re.I): bad(10, f"{f}: binary type the portal holds for a reviewer")
    if "package.json" in ALL and any(l in ALL for l in ("package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb")):
        bad(10, "a root package.json with a lockfile reads as a dependency tree to be installed")

    # 11 — README words outside code, LICENSE
    if os.path.exists("README.md"):
        words, fenced = 0, False
        for l in text("README.md").split("\n"):
            if l.startswith("```"): fenced = not fenced; continue
            if not fenced: words += len(l.split())
        if words < 40: bad(11, f"README.md has {words} words outside code, fewer than 40")
    else: bad(11, "no README.md")
    if not any(re.match(r"LICENSE", f) for f in ALL if "/" not in f): bad(11, "no LICENSE")

    # 2.4 — invisible characters, the words the listing reads as a tell, vendor names in the cards
    NOWORD = re.compile(r"always-on|silently|self-initiated", re.I)
    def invisible(path, lines):
        for n, l in lines:
            for c in l:
                if c in "\u00a0\u202f" or unicodedata.category(c) == "Cf":
                    bad("2.4", f"{path}:{n}: U+{ord(c):04X} ({unicodedata.name(c, 'unnamed')}) in a listing text")
                    break
    def numbered(t): return list(enumerate(t.split("\n"), 1))
    def strings(node, acc):
        if isinstance(node, str): acc.append(node)
        elif isinstance(node, dict):
            for v in node.values(): strings(v, acc)
        elif isinstance(node, list):
            for v in node: strings(v, acc)
    FIELDS = {"name", "displayName", "description", "shortDescription", "longDescription"}
    def fields(node, acc):
        if isinstance(node, dict):
            for k, v in node.items():
                if k in FIELDS and isinstance(v, str): acc.append((k, v))
                else: fields(v, acc)
        elif isinstance(node, list):
            for v in node: fields(v, acc)
    ALLOWED_PRODUCTS = re.compile(r"Claude (Code|Cowork|Desktop)")
    VEND = re.compile(r"(^|[^A-Za-z_])(" + VENDORS + r")([^A-Za-z_]|$)")
    for f in ALL:
        if not os.path.isfile(f): continue
        if f.endswith(".json"):
            t = text(f); invisible(f, numbered(t))
            try: j = json.loads(t)
            except ValueError: continue
            vals = []; strings(j, vals)
            for v in vals:
                m = NOWORD.search(v)
                if m: bad("2.4", f"{f}: «{m.group(0)}» in a value: {v[:60]!r}")
            if f in MANIFESTS:
                fl = []; fields(j, fl)
                for k, v in fl:
                    rest = ALLOWED_PRODUCTS.sub("", re.sub(r"\s+", " ", v))
                    m = VEND.search(rest)
                    if m: bad("2.4", f"{f}: vendor name «{m.group(2)}» in {k}: {v[:60]!r}")
        elif re.fullmatch(r"skills/[^/]+/agents/[^/]+\.ya?ml", f):
            t = text(f); invisible(f, numbered(t))
            for n, l in numbered(t):
                if not l.lstrip().startswith("#") and NOWORD.search(l):
                    bad("2.4", f"{f}:{n}: «{NOWORD.search(l).group(0)}» in a value: {l.strip()[:60]}")
    # the card the director pastes into the portal: its texts must carry no invisible character
    if os.path.isfile("docs/directory-card.md"): invisible("docs/directory-card.md", numbered(text("docs/directory-card.md")))
    for p in SKILLS:
        ok, fm = frontmatter(p)
        invisible(p, fm)
        desc, ind = [], False
        for n, l in fm:
            m = re.match(r"^([^\s#][^:]*):", l)
            if m: ind = (m.group(1) == "description")
            if ind: desc.append((n, l))
        for n, l in desc:
            m = NOWORD.search(l)
            if m: bad("2.4", f"{p}:{n}: «{m.group(0)}» in the description: {l.strip()[:60]}")

else:  # release
    # 13 — the archive, checked as a directory
    junk = re.compile(r"(^|/)(__MACOSX|\.DS_Store)(/|$)|(^|/)\._")
    total = 0
    for f in ALL:
        if os.path.islink(f): bad(13, f"{f}: symlink (the portal blocks them)")
        if junk.search(f): bad(13, f"{f}: macOS archive debris")
        if os.path.isfile(f) and not os.path.islink(f): total += os.path.getsize(f)
    if len(ALL) > 5000: bad(13, f"{len(ALL)} entries, more than 5000")
    if total > 100 * 1024 * 1024: bad(13, f"{total} bytes, more than 100 MB")

    # R1 — skill frontmatter keys
    for p in SKILLS:
        ok, fm = frontmatter(p)
        if not ok: bad("R1", f"{p}: line 1 is not ---"); continue
        for n, l in fm:
            m = re.match(r"^([^\s#][^:]*):", l)
            if m and m.group(1) not in ("name", "description", "allowed-tools"):
                bad("R1", f"{p}:{n}: frontmatter key outside name, description, allowed-tools: {m.group(1)}")
    # R2 — a shell variable named like a credential, in any shell file
    cred = re.compile(r"(^|[^A-Za-z0-9])(pass|passwd|password|token|secret|apikey|api_key)(_[A-Za-z0-9_]*)?=", re.I)
    for f in ALL:
        if not os.path.isfile(f) or os.path.islink(f): continue
        t = text(f)
        if f.endswith(".sh") or f.startswith(".githooks/") or re.match(r"#!.*\b(ba|z|da)?sh\b", t):
            for n, l in enumerate(t.split("\n"), 1):
                if cred.search(l): bad("R2", f"{f}:{n}: a variable named like a credential: {l.strip()}")
    # R3 — download and run, in a README
    dl = re.compile(r"(^|[^A-Za-z])(npx|uvx|bunx)[ \t]|curl[^|\n]*\|[ \t]*(sudo[ \t]+)?(ba|z|da)?sh\b|\|[ \t]*(ba|z)?sh\b")
    for f in ALL:
        if re.fullmatch(r"README[^/]*\.md", f):
            for n, l in enumerate(text(f).split("\n"), 1):
                if dl.search(l): bad("R3", f"{f}:{n}: a download-and-run line: {l.strip()}")
    # R4 / R5 — icon file, allowed list
    # The key set of the reference build 0bf2255 (`git show 0bf2255:.claude-plugin/plugin.json`;
    # selftest.sh compares this line with it). The portal warned about an `icon` field and, separately,
    # «4 unknown fields» it did not name (map of 06.12). The scanned version 1dc8450 had exactly this set
    # plus `icon` (`git show 1dc8450:.claude-plugin/plugin.json`), so those four ARE inside this set and
    # R4 does not catch them: a warning tier, not a blocker. A key outside this set is red here.
    REF_KEYS = {"name", "displayName", "version", "description", "author", "homepage", "repository",
                "documentationUrl", "supportUrl", "privacyPolicyUrl", "termsOfServiceUrl", "license", "keywords"}
    if os.path.exists(".claude-plugin/plugin.json"):
        try: pj = json.loads(text(".claude-plugin/plugin.json"))
        except ValueError: pj = None; bad("R4", ".claude-plugin/plugin.json: invalid JSON")
        if isinstance(pj, dict):
            if "icon" in pj: bad("R4", f".claude-plugin/plugin.json: an `icon` field ({pj['icon']!r}); the portal warns on the field, the icon file is found by convention")
            extra = sorted(k for k in pj if k not in REF_KEYS and k != "icon")
            if extra: bad("R4", f".claude-plugin/plugin.json: key(s) outside the reference build's set: {', '.join(extra)}")
    allowed = [r"skills/[^/]+/SKILL\.md", r"skills/[^/]+/references/.+\.md", r"\.claude-plugin/(plugin|marketplace)\.json",
               r"README(\.en)?\.md", r"LICENSE", r"PRIVACY_POLICY[^/]*\.md", r"TERMS[^/]*\.md", r"SECURITY\.md", r"SUPPORT\.md",
               r"TRADEMARKS(\.ru)?\.md", r"assets/icon\.png"]
    # One line per top-level entry, not per file: a whole tools/ is one finding, not 190.
    stray = {}
    for f in ALL:
        if not any(re.fullmatch(a, f) for a in allowed):
            stray.setdefault(f.split("/")[0] if "/" in f and not f.startswith(("skills/", ".claude-plugin/")) else f, []).append(f)
    for top, fs in sorted(stray.items()):
        bad("R5", f"{top}: outside the allowed list of a release tree" + (f" ({len(fs)} files, e.g. {fs[0]})" if len(fs) > 1 else ""))

if out: print("\n".join(out))
PY

# ── item 12: secrets (tracked and untracked) ────────────────────────────────────────
if [ "$mode" = default ] && [ -e .git ]; then
  git grep --untracked -nEi \
    -e '(api[_-]?key|secret|token|passw(or)?d)["'"'"']?[[:space:]]*[:=][[:space:]]*["'"'"']?[A-Za-z0-9_./+=-]{16,}' \
    -e 'ghp_[A-Za-z0-9]{36}' -e 'github_pat_[A-Za-z0-9_]{40,}' -e 'sk-[A-Za-z0-9_-]{32,}' -e 'AKIA[0-9A-Z]{16}' \
    | sed 's/^/check-listing: item 12 — secret-shaped: /' >> "$findings" || true
fi

# ── release mode: items 2 and 3 ─────────────────────────────────────────────────────
if [ "$mode" = release ]; then
  ver=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' .claude-plugin/plugin.json 2>/dev/null | head -n 1)
  if [ -z "$ver" ]; then
    finding "2 — no version in .claude-plugin/plugin.json"
  elif [ -n "$src" ]; then
    if ! git -C "$src" rev-parse --git-dir >/dev/null 2>&1; then
      finding "2 — the source $src is not a git repository"
    else
      tag=
      for t in "v$ver" "$ver"; do
        if git -C "$src" rev-parse -q --verify "refs/tags/$t" >/dev/null 2>&1; then tag=$t; break; fi
      done
      if [ -n "$tag" ]; then
        tc=$(git -C "$src" rev-parse "$tag^{}"); hc=$(git -C "$src" rev-parse HEAD)
        [ "$tc" = "$hc" ] || finding "2 — HEAD $hc is not tag $tag^{} $tc at the same version $ver"
      elif [ "$require_tag" -eq 1 ]; then
        finding "2 — no tag v$ver (--require-tag)"
      else
        echo "check-listing: note — no tag for $ver; a directory build carries none (pass --require-tag for a main release)" >&2
      fi
    fi
  elif [ "$require_tag" -eq 1 ]; then
    finding "2 — --require-tag needs a git source to look the tag up in: $tree is not a git repository, pass --source <repo>"
  else
    echo "check-listing: note — $tree is not a git repository and no --source: item 2 (tag) NOT checked" >&2
  fi

  if [ "$validate" -eq 0 ]; then
    echo "check-listing: note — --no-validate: item 3 NOT run" >&2
  elif command -v claude >/dev/null 2>&1; then
    v=$(claude plugin validate "$tree" --strict 2>&1) || finding "3 — claude plugin validate --strict failed: $(printf '%s' "$v" | tail -n 3 | tr '\n' ' ')"
    v=$(claude plugin validate "$tree" --strict --profile directory 2>&1) || finding "3 — claude plugin validate --strict --profile directory failed: $(printf '%s' "$v" | tail -n 3 | tr '\n' ' ')"
    if [ -d skills ]; then
      v=$(claude plugin validate "$tree/skills" --strict 2>&1) || finding "3 — claude plugin validate ./skills --strict failed: $(printf '%s' "$v" | tail -n 3 | tr '\n' ' ')"
    fi
  else
    echo "check-listing: note — claude is not on PATH: item 3 (validate) NOT run, this verdict says nothing about it" >&2
  fi
fi

n=$(grep -c . "$findings" || true)
if [ "$n" -gt 0 ]; then
  cat "$findings"
  printf 'check-listing: FAIL — %s finding(s) (%s mode)\n' "$n" "$mode"
  exit 1
fi
if [ "$mode" = default ]; then
  printf 'check-listing: ok — items 1, 4-12 and 2.4 clean (items 14, 15 are manual)\n'
else
  printf 'check-listing: ok — release tree %s: no finding in items 2, 3, 13 and R1-R5; an item named in a note above was NOT checked; items 14, 15 are manual\n' "$tree"
fi
