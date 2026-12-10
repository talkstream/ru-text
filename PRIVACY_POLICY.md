# Privacy Policy

**Last updated:** 8 December 2026 · [Русская версия](PRIVACY_POLICY.ru.md)

**Publisher:** Arseniy Kamyshev (Individual Entrepreneur Arseniy Sergeevich Kamyshev), the author of ru-text.

## In short

ru-text is a Russian proofreading skill for AI agents: Markdown files with instructions and reference files. It has no server, no account
and no analytics, and its publisher receives none of your data. The text you give the agent is read by
the AI product you use the skill in, and that product's own privacy policy applies to it.

## What ru-text is

Markdown files: three skills — `ru-text`, `ru-check`, `ru-score` — with their reference files,
and the plugin manifests the catalogues require. None of these files is a program: nothing in them runs
as code, opens a network connection or stores data.

## The data a request involves

- **What is read.** When you ask the agent to proofread, edit or score a text, the agent reads
  that text — the message you sent or the file you named — together with the ru-text reference
  files.
- **Why.** Only to answer that request, in that conversation.
- **Who receives it.** Nobody on the publisher's side. The conversation is processed by your AI
  product and its model provider (for example Anthropic for Claude, or OpenAI for ChatGPT and Codex),
  under their terms and privacy policies.
- **How long it is kept.** ru-text keeps nothing. How long a conversation is kept is decided by
  your AI product and your settings in it.
- **Files.** `ru-check` and `ru-score` are instructed never to write files; in Claude Code (except the build for the Claude directory) the file-writing tools are also removed from them, see [docs/read-only-enforcement.md](docs/read-only-enforcement.md). `ru-text` returns the corrected text and
  changes a file only when you ask it to.

## What ru-text does not do

- collect, store or send personal data;
- make network requests;
- track usage, run analytics or telemetry, or set cookies;
- require an account or a login.

## The website

[ru-text.org](https://ru-text.org) is a static site served by GitHub Pages. It has no analytics
and no cookies of its own; GitHub processes visit data under the
[GitHub Privacy Statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement).

## Children

ru-text collects no data from anyone, children included.

## Changes

The date above marks the current version. Every change is in the public history of the
[repository](https://github.com/talkstream/ru-text/commits/main/PRIVACY_POLICY.md).

## Contact

[support@ru-text.org](mailto:support@ru-text.org) or an
[issue on GitHub](https://github.com/talkstream/ru-text/issues). Security reports go to
[security@ru-text.org](mailto:security@ru-text.org); see [SECURITY.md](SECURITY.md).
