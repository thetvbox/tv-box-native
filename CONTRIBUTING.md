# Contributing

Thanks for helping build TV Box. A few rules keep `main` always shippable.

## Getting started

1. Follow the quick start in [`README.md`](README.md); the app runs on sample data with no keys.
2. Read [`docs/DEVELOPER_GUIDE.md`](docs/DEVELOPER_GUIDE.md) for where things live and the house rules.
3. Look for an open issue, or open one describing what you want to change before starting anything large.

## How changes reach main

1. **Team Watermelon members** (the Contributors team) clone this repository and push branches to it directly. **Everyone else** forks it on GitHub and pushes branches to their fork.
2. Name the branch for the change, such as `fix/notification-tap` or `feature/season-ratings`, and branch from `main`.
3. Commit in small, focused commits with clear, imperative messages.
4. Open a pull request into `thetvbox/tv-box-native:main` and fill in the template.
5. CI runs on every pull request (for anyone outside the team, once the owner approves it). The owner reviews and merges once CI is green and every conversation is resolved. A new push after approval needs a fresh review.

Nobody but the owner can push to `main`, merge into it, force-push it, or delete it. Pull requests are merged by squash or rebase, so `main` stays a straight line.

## Before you open a pull request

- Run `./scripts/verify.sh lint`, `coverage`, and `build`, plus the UI tests your change touches (list them in `.verify/only-testing`). UI test coverage stays at 100% and package coverage at its minimum.
- Check every screen you changed in light and dark mode and at the largest text size, and add screenshots to the pull request.
- Don't commit `Secrets.swift`, a changed `DEVELOPMENT_TEAM`, or anything in `.verify/`.
- Changes to `supabase/` need a test, and the owner applies them after merging.

## Secrets

Never commit keys, tokens, or passwords. Real keys live in `tv-box-native/Core/Secrets.swift`, which git ignores. See [`SECURITY.md`](SECURITY.md) to report a security problem privately.
