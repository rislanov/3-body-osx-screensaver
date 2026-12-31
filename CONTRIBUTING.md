# Contributing to ThreeBody

Open a pull request (PR) from a branch into `main`. Describe the change, how you tested it and any checks you skipped. See the [development guide](docs/DEVELOPMENT.md) and [hardware checks](docs/ACCEPTANCE.md).

## Documentation

Write technical guides and reports in English. For the README, changelog, release notes, galleries and installer pages, you can contribute in English, Russian or Serbian (Cyrillic). One language is enough for a PR. Mention any translations that need updating so maintainers can finish them before release.

## Privacy

Never commit private data, passwords, tokens, private keys, signing identities or local environment files. Keep raw logs, crash dumps and traces out of Git. Before sharing diagnostics in a PR or issue, replace personal details, usernames, hostnames, machine IDs and local paths with placeholders. Check screenshots and their metadata. Include only the hardware details needed to reproduce the problem.

Before committing, inspect `git status --short` and `git diff --cached` for sensitive data. Open staged images and other binary files separately.
