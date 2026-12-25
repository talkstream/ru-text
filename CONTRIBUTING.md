# Contributing to ru-text

Thank you for your interest in improving Russian text quality for AI coding agents.

## How to contribute

### Report issues

Found a wrong rule, a missing pattern, or a plugin bug? [Open an issue](https://github.com/talkstream/ru-text/issues/new/choose).

### Suggest rules

New rules go to one of the `skills/ru-text/references/addenda-*.md` files (AD-1, AD-2, ...), not to domain reference files; the index `addenda.md` says which rules live where. Include:
- The rule itself (wrong/correct pair)
- Which domain it belongs to
- A published source if applicable

### Fix or improve existing rules

1. Fork the repository
2. Edit the relevant file in `skills/ru-text/references/`
3. Submit a pull request with a clear description

### Important conventions

- **All formulations must be original** — no verbatim quotes from any source
- **Never imply source authors endorse this plugin**
- **Never use author names in section headers** (e.g., use "Clean language principles, cf. N. Gal" not "Nora Gal's principles")
- **Comments in code: English.** Rule content: Russian where appropriate
- **Reference files over 100 lines must have a Table of Contents**
- **The plugin must follow its own typography rules** (dogfooding)

### What you don't need

- No build step, no dependencies — this is a pure Markdown plugin
- No test suite to run (though we welcome suggestions for automated rule validation)

### Commit messages

Use [conventional commits](https://www.conventionalcommits.org/):
- `fix:` for rule corrections
- `feat:` for new rules or features
- `docs:` for README/documentation changes

## What this repository accepts, and what it does not

This repository holds **the corpus — rules written as prose — and the tools that check this
repository against itself**. Some tools take a directory or file argument, but what none of them
does is apply the rules to your text: no script here reads outside prose and hands back either a
corrected version or a list of findings against the corpus.

That is a deliberate line, not an accident of history, so a pull request that crosses it will be
declined however good it is: **a deterministic tool that applies these rules to arbitrary user
text — correcting it or reporting on it — does not belong here.** (The skills are not that: they
work through the model reading the rules.) If you want to build one from these rules, you are
free to — the corpus is MIT, and that includes commercial use. It simply lives in your
repository rather than this one.

What is very welcome: new rules and corrections to existing ones, counter-examples that keep a
rule from firing on live speech, translations, and reports of false positives with the text that
caused them.

### What a new rule needs

- **A ground that can be read.** A reference book, a standard or an open example of use. «The
  model once corrected it this way» is not a ground: the next run may do otherwise.
- **An example and a counter-example.** The phrase before and after, and a phrase that looks the
  same and is right as it stands.
- **No clash with a rule already here.** Name the closest one and say what yours adds.

New rules from practice go into the `addenda-*.md` files beside `addenda.md` and take the next free
AD number; numbers already given are never changed.

## Code of Conduct

Be respectful. We're here to make Russian text better, not to argue about it. This project follows the [Contributor Covenant](CODE_OF_CONDUCT.md) — please read it before participating.

## License

By contributing — a pull request, or a rule, example or correction proposed in an issue or a comment — you
confirm that it is your own work or that you have the right to submit it, and you license it under the
[MIT License](LICENSE) to everyone: free of charge, worldwide, for the full term of copyright, including use
in closed and paid products.
