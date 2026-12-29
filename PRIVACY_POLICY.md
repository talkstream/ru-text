# Privacy Policy

**Last updated:** 29 December 2026 · [Русская версия](PRIVACY_POLICY.ru.md)

**Publisher:** Arseniy Kamyshev (Individual Entrepreneur Arseniy Sergeevich Kamyshev), the author of ru-text.

## In short

ru-text is a Russian proofreading skill for AI agents: Markdown files with instructions and reference files. The skill has no server, no account
and no analytics, and through it the publisher receives none of your data. The ru-text server and the check on the site have
[a policy of their own](https://ru-text.org/en/service/privacy/). The text you give the agent is read by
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

## What the skill does not do

- collect, store or send personal data;
- make network requests;
- track usage, run analytics or telemetry, or set cookies;
- require an account or a login.

## The website

[ru-text.org](https://ru-text.org) is a static site served by GitHub Pages. GitHub processes visit data under the
[GitHub Privacy Statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement).

On the page “Check a paragraph” the text you have pasted goes to the server of ru-text when you press “Check”. Before that, when you touch
the field, a request for a pass goes there, with no text in it. What happens to them is said in the [policy of the
service](https://ru-text.org/en/service/privacy/). No other page of the site sends your texts anywhere.

The site has a counter of our own. It counts actions, not people: how many times a day each of eight events happened.

- **A visit to the site** and where you came from: directly, from Google, Yandex, Bing, GitHub, ChatGPT, Claude, Telegram, Habr or from
  another site. The address of that page is not sent.
- **The answer to “Where do you write?”**: ChatGPT, Claude, a chat (Alice, GigaChat, DeepSeek), an agent (Claude Code, Codex, Cursor)
  or another program.
- **Copying with a button** and the place of the button: under one of these answers or in another part of the page. The copied text is
  not sent.
- **Going** to the ru-text card in ChatGPT or to the plugins page in Claude.
- **Going** to the page of a ru-text release on GitHub.
- **A press** on an email address or on Telegram.
- **The answer “Yes”** to the question “Does it match?”.
- **The answer “No”** to it, or a hint you opened, with the reason: the card did not open, the menu has no such item, the program is old,
  the answer does not match, another reason.

The last two come with your answer to “Where do you write?”, and every event with the page of the site and the language of the page.
There is nothing else in an event: no name, nothing about your device, no text you are proofreading. The counter sets no cookies, gives
you no number and writes nothing into your browser, so two actions of one person cannot be linked.

The event goes to our address go.ru-text.org on the Cloudflare network. Like any host, Cloudflare sees the IP address of the request
and what the browser says about itself, and handles this under its own [privacy policy](https://www.cloudflare.com/privacypolicy/).
We record neither: the address is needed for a minute, to cut off a flood of requests. All we keep is totals for a day. They are kept
for two years.

**How to refuse.** Turn on Do Not Track or Global Privacy Control in your browser, and the counter will send nothing. Without JavaScript the
counter is silent too.

The publisher, Individual Entrepreneur Arseniy Sergeevich Kamyshev, is responsible for the counter. Questions:
[support@ru-text.org](mailto:support@ru-text.org).

## Children

Neither the skill nor the counter of the site keeps data about people, children included. What the server keeps is said in its own policy.

## Changes

The date above marks the current version. Every change is in the public history of the
[repository](https://github.com/talkstream/ru-text/commits/main/PRIVACY_POLICY.md).

## Contact

[support@ru-text.org](mailto:support@ru-text.org) or an
[issue on GitHub](https://github.com/talkstream/ru-text/issues). Security reports go to
[security@ru-text.org](mailto:security@ru-text.org); see [SECURITY.md](SECURITY.md).
