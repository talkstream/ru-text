#!/bin/sh
# check-neutral.sh — the skills speak of «the model», never of one vendor's model.
#
#     tools/check-neutral.sh              the tracked skill files of this repository
#     tools/check-neutral.sh <tree>       the skill files of a directory (build-release-tree.sh runs it on
#                                         its output: a transform can write a name the source never had)
#
# The same SKILL.md and references are read by Claude Code, Codex, ChatGPT, Cursor, Copilot,
# Gemini CLI and the rest. An instruction that says «Claude, do X» tells every other host's
# model that the text was not written for it. OpenAI's plugin guidelines ask for exactly this
# neutrality, and the plan of 3.0 (step 2.3) made it a gate rather than a habit.
#
# What passes: a host named as a PRODUCT — «Claude Code», «Claude Cowork», «Claude Desktop»,
# where a sentence describes how that host behaves («In Claude Code the folder is …») — and the
# `${CLAUDE_SKILL_DIR}` token, which only Claude Code expands. What fails: any other occurrence
# of a vendor or model name in a tracked skill file. Measured on 07.12.2026: 8 occurrences,
# six «Claude Code» and two «Claude Cowork», both of the latter broken across a line
# («measured in Claude» / «Cowork»), which is why lines are folded before matching — a
# line-based check would have flagged sentences that are fine. The first draft of this gate
# allowed only «Claude Code» and went red on those two: a product list is written from the
# tree, not from memory.
#
# The list of names is closed and written here, not inferred: a vendor added later is added
# to this line on purpose. Matching is whole-word, case-sensitive: `~/.claude/` (a path) and
# `CLAUDE_SKILL_DIR` (the token) are not the product name.

set -eu
export LC_ALL=C

[ $# -le 1 ] || { echo "usage: tools/check-neutral.sh [<tree>]" >&2; exit 2; }
if [ $# -eq 1 ]; then
  [ -d "$1/skills" ] || { echo "check-neutral: $1 has no skills/ directory" >&2; exit 2; }
  tree=$(CDPATH= cd -- "$1" && pwd)
fi
cd "$(dirname "$0")/.."

# VENDORS is also read by check-listing.sh (item 2.4, the manifests' text); keep it on one line.
VENDORS='Claude|Anthropic|ChatGPT|OpenAI|Codex|Gemini|Copilot|Cursor|GPT'

if [ -n "${tree:-}" ]; then
  cd "$tree"
  files=$(find skills -type f | grep -E '\.(md|ya?ml)$' || true)
else
  files=$(git ls-files skills | grep -E '\.(md|ya?ml)$' || true)
fi
[ -n "$files" ] || { echo "check-neutral: no tracked skill files — nothing was checked" >&2; exit 1; }

n=0
hits=0
for f in $files; do
  n=$((n + 1))
  # Fold every run of whitespace to one space, then remove what is allowed. What remains of a
  # vendor name is a finding.
  rest=$(tr '\n\t' '  ' < "$f" | sed -E 's/ +/ /g; s/Claude (Code|Cowork|Desktop)//g; s/CLAUDE_SKILL_DIR//g')
  found=$(printf '%s' "$rest" | grep -oE "(^|[^A-Za-z_])($VENDORS)([^A-Za-z_]|$)" | wc -l | tr -d ' ')
  if [ "$found" -gt 0 ]; then
    hits=$((hits + found))
    printf 'check-neutral: %s — %s vendor name(s) outside a product name:\n' "$f" "$found"
    printf '%s' "$rest" | grep -oE ".{0,40}(^|[^A-Za-z_])($VENDORS)([^A-Za-z_]|$).{0,40}" | sed 's/^/    /'
  fi
done

if [ "$hits" -gt 0 ]; then
  printf 'check-neutral: FAIL — %s occurrence(s); say «the model» (or «модель»), name a host only as a product\n' "$hits"
  exit 1
fi
printf 'check-neutral: ok — %s skill files, no vendor named outside a product name\n' "$n"
