# tv-box-native

Before any work in this repo, read `.claude/skills/tv-box-native-development/SKILL.md` and `docs/IMPLEMENTATION_PLAN.md`. Rule 0 in `SKILL.md` outranks everything: iOS native first, parity with the web app second.

Commit locally in small commits straight on `main` (no feature branches); push only when the owner says so. Commit messages carry no Co-Authored-By trailer (owner's instruction). This applies to the owner's sessions only: anyone else works on a branch and opens a pull request, as `CONTRIBUTING.md` describes.

UI tests: run only the UI test classes or tests a change affects (narrow with `.verify/only-testing`). Run the full UI suite (`./scripts/verify.sh ui` with nothing narrowed, `uiall`, or `all`) only when the owner explicitly asks for it.
