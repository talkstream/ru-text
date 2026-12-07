#!/bin/sh
# check-listing.sh — what the catalogues look at before they look at the product.
#
#     tools/check-listing.sh                    items 1, 4-12 of the pre-submission checklist, this repo
#     tools/check-listing.sh --release [tree] [--require-tag] [--no-validate]
#                                               items 2, 3, 13 plus the causes the Claude directory
#                                               portal actually blocked versions on, against a
#                                               release tree (a directory, default .)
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
#
# RELEASE MODE, against the tree that is to be submitted (the output of tools/build-release-tree.sh,
# or a checkout):
#   2  the version's tag, if it exists, peels to HEAD (a re-tagged or moved HEAD at the same version
#      ships different bytes under one number); --require-tag also demands that the tag exists
#      (a main release; a directory build carries none, CLAUDE.md «Git»)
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
#   R4 an `icon` field in .claude-plugin/plugin.json whose file is absent
#   R5 a file outside the allowed list: skills/<n>/SKILL.md and skills/<n>/references/**,
#      .claude-plugin/{plugin,marketplace}.json, README.md, README.en.md, LICENSE,
#      PRIVACY_POLICY*.md, TERMS*.md, SECURITY.md, SUPPORT.md, assets/icon.png (the validator's
#      conventional icon path: with no icon file at all `validate --strict --profile directory`
#      fails ICON_MISSING, measured 07.12.2026) and the file plugin.json's `icon` names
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
while [ $# -gt 0 ]; do
  case $1 in
    --release) mode=release ;;
    --require-tag) require_tag=1 ;;
    --no-validate) validate=0 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    -*) echo "check-listing: unknown option $1" >&2; exit 2 ;;
    *) tree=$1 ;;
  esac
  shift
done
if [ "$mode" = default ]; then
  [ -z "$tree" ] || { echo "check-listing: a tree argument needs --release" >&2; exit 2; }
  tree=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
else
  tree=${tree:-.}
  [ -d "$tree" ] || { echo "check-listing: not a directory: $tree" >&2; exit 2; }
  tree=$(CDPATH= cd -- "$tree" && pwd)
fi
cd "$tree"

findings=$(mktemp "${TMPDIR:-/tmp}/check-listing.XXXXXX")
trap 'rm -f "$findings"' EXIT INT TERM
finding() { printf 'check-listing: item %s\n' "$1" >> "$findings"; }

# ── the line-oriented checks ────────────────────────────────────────────────────────
python3 -I - "$mode" "$tree" >> "$findings" <<'PY'
import json, os, re, subprocess, sys

mode, root = sys.argv[1], sys.argv[2]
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
        i = j.get("interface") or ((j.get("extensions") or {}).get("com.openai") or {}).get("interface")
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
    icon = None
    if os.path.exists(".claude-plugin/plugin.json"):
        try: icon = json.loads(text(".claude-plugin/plugin.json")).get("icon")
        except ValueError: bad("R4", ".claude-plugin/plugin.json: invalid JSON")
    if icon is not None and not os.path.isfile(os.path.normpath(icon)):
        bad("R4", f".claude-plugin/plugin.json: icon names a missing file: {icon}")
    allowed = [r"skills/[^/]+/SKILL\.md", r"skills/[^/]+/references/.+", r"\.claude-plugin/(plugin|marketplace)\.json",
               r"README(\.en)?\.md", r"LICENSE", r"PRIVACY_POLICY[^/]*\.md", r"TERMS[^/]*\.md", r"SECURITY\.md", r"SUPPORT\.md",
               r"assets/icon\.png"]
    if isinstance(icon, str): allowed.append(re.escape(os.path.normpath(icon)))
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
  elif [ -e .git ]; then
    tag=
    for t in "v$ver" "$ver"; do
      if git rev-parse -q --verify "refs/tags/$t" >/dev/null 2>&1; then tag=$t; break; fi
    done
    if [ -n "$tag" ]; then
      tc=$(git rev-parse "$tag^{}"); hc=$(git rev-parse HEAD)
      [ "$tc" = "$hc" ] || finding "2 — HEAD $hc is not tag $tag^{} $tc at the same version $ver"
    elif [ "$require_tag" -eq 1 ]; then
      finding "2 — no tag v$ver (--require-tag)"
    else
      echo "check-listing: note — no tag for $ver; a directory build carries none (pass --require-tag for a main release)" >&2
    fi
  else
    echo "check-listing: note — $tree is not a git repository: item 2 (tag) not applicable" >&2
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
  printf 'check-listing: ok — items 1, 4-12 clean (items 14, 15 are manual)\n'
else
  printf 'check-listing: ok — release tree %s: no finding in items 2, 3, 13 and R1-R5; an item named in a note above was NOT checked; items 14, 15 are manual\n' "$tree"
fi
