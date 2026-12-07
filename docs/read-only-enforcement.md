# ru-check and ru-score: how «read-only» was verified

The two check skills used to carry these measurements in their own text. Since 3.0 the skills
say only what the model needs to act on, and the evidence lives here (decision of 30.11.2026,
item 3: measurement logs leave `SKILL.md` for `docs/`).

## `disallowed-tools` in Claude Code — verified on 2.1.220

`disallowed-tools` removes the listed tools from the pool while the command is active. This was
verified on Claude Code 2.1.220 by attempting a write through `Write`, through `Bash`
redirection, through `Monitor`, and through a delegated subagent: every path was denied and no
file was created. `allowed-tools` alone would not achieve this; that field pre-approves tools,
it does not restrict them.

The command-executing tools on the list — `Bash`, `PowerShell` and `Monitor` — are the ones
identified and tested on 2.1.220. `Monitor` is easy to miss: it runs commands too, and it
follows `Bash` permission rules, so a broad `Bash` allow-rule silently pre-approves it while a
`disallowed-tools: Bash` entry does not remove it.

## A shell call on a host without `disallowed-tools` — measured in Claude Cowork on 12.08.2026

An opening `ls` returned «Permission to use Bash has been denied» in red before the search found
the corpus anyway. The call bought nothing and cost the reader a scare. That is why both skills
tell the model to search with file tools and never with a shell.
