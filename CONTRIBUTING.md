# Contributing to ThreeBody

[English](CONTRIBUTING.md) · [Русский](CONTRIBUTING_RU.md) · [Srpski](CONTRIBUTING_SR.md)

Open a pull request (PR) from a branch into `main`. Describe the change, how you tested it and any checks you skipped. See the [development guide](docs/DEVELOPMENT.md) and [hardware checks](docs/ACCEPTANCE.md).

## Documentation in three languages

Update the English, Russian and Serbian (Latin script) versions of every affected README and guide in the same PR. For new documents, use `Guide.md`, `Guide_RU.md` and `Guide_SR.md` in the same directory. Link the three versions below the title and keep links to other guides in the reader’s language. If you need translation help, mention the language and file in the PR.

## Privacy

Never commit private data, passwords, tokens, private keys, signing identities or local environment files. Keep raw logs, crash dumps and traces out of Git. Before sharing diagnostics in a PR or issue, replace personal details, usernames, hostnames, machine IDs and local paths with placeholders. Check screenshots and their metadata. Include only the hardware details needed to reproduce the problem.

Before committing, inspect `git status --short` and `git diff --cached` for sensitive data. Open staged images and other binary files separately.
