# tv-box-native

Before any work in this repo, read `.claude/skills/tv-box-native-development/SKILL.md` and `docs/IMPLEMENTATION_PLAN.md`.

Owner's standing instruction (SKILL.md Rule 0, applies to every phase and all future maintenance): build iOS native first, parity second. The web app defines what the app must do, never how. For every feature, research the newest iOS 27 way (Liquid Glass system materials, APNs pushes, widgets, Live Activities, Siri, haptics, and so on) and build what the prettiest iOS apps would do, even when it differs from the web. Revisit finished work when a more native way appears. Use iOS's own UI (system prompts, sheets, pickers, menus) wherever it exists instead of drawing our own; Liquid Glass and light/dark are mandatory and tested in both appearances; aim for an extraordinary, slick, modern feel like the best App Store apps.

Commit locally in small commits straight on `main` (no feature branches); push only when the owner says so. Commit messages carry no Co-Authored-By trailer (owner's instruction). This applies to the owner's sessions only: anyone else works on a branch (pushed here by Contributors team members, or to their own fork) and opens a pull request, as `CONTRIBUTING.md` describes.

UI tests: run only the UI test classes or tests a change affects (narrow with `.verify/only-testing`). Run the full UI suite (`./scripts/verify.sh ui` with nothing narrowed, or `all`) only when the owner explicitly asks for it.
