# Contributing

Thanks for helping build TV Box. A few rules keep `main` always shippable.

## How changes reach main

1. Create a branch from `main`, named for the change, such as `fix/notification-tap` or `feature/season-ratings`.
2. Commit in small, focused commits with clear messages.
3. Push the branch and open a pull request into `main`, filling in the template.
4. CI must pass, every review conversation must be resolved, and the owner reviews and merges it.

Nobody but the owner can push to `main`, merge into it, force-push it, or delete it. Pull requests are merged by squash or rebase, so `main` stays a straight line.

## Before you open a pull request

- Read `.claude/skills/tv-box-native-development/SKILL.md` for the engineering rules (iOS native first, Liquid Glass, light and dark mode, constants, one-line comments, tests) and `docs/IMPLEMENTATION_PLAN.md` for the roadmap.
- Run `./scripts/verify.sh lint`, `coverage`, `build`, and the UI tests your change touches (list them in `.verify/only-testing`). UI test coverage stays at 100% and package coverage at its minimum.
- Check every screen you changed in light and dark mode and at the largest text size, and add screenshots to the pull request.

## Secrets

Never commit keys, tokens, or passwords. Real keys live in `tv-box-native/Core/Secrets.swift`, which git ignores. See `SECURITY.md` to report a security problem.
