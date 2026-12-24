# Claude Code project context: goblin-widgets

One iPhone app that holds a Home Screen and Lock Screen widget for each of the eight Workshop goblins. Set up with Start Green Stay Green. Read [README.md](README.md) and [docs/decisions.md](docs/decisions.md) first.

## This project's rules

1. **Private stays private.** Freedom, Mood and Gumption show counts at most. Text from a server reaches a widget only through `PrivacyFilter`. Don't decode titles, asks or the mood wheel.
2. **Read only.** The app asks for read scopes and calls only the `*_show_dashboard` tools.
3. **The look is settled.** Drawings come from `art/art.js` and colors from `art/colors.json`. Never edit the asset catalog by hand: run `node scripts/export-art.mjs`.
4. **Color never tells goblins apart alone.** Iron, Habit and Shoppin' share an orange, so the hat and the name always show.
5. **Calm words.** Nothing is overdue, a blank day isn't a miss, and there are no conclusions about mood.
6. **Made-up samples only,** and only in the gallery and the tests. A widget never shows sample numbers as the person's own.

## Stay green

More in [.claude/docs/](.claude/docs/): [principles](.claude/docs/principles.md), [quality](.claude/docs/quality-standards.md), [workflow](.claude/docs/workflow.md), [testing](.claude/docs/testing.md), [tools](.claude/docs/tools.md) and [troubleshooting](.claude/docs/troubleshooting.md).

1. **Gate 1:** `./scripts/check-all.sh` exits 0.
2. **Gate 2:** CI is green, on Linux and on the Mac.
3. **Gate 3:** each new rule in GoblinCore has a test that fails when the rule is broken.
4. **Gate 4:** the Claude review says LGTM for the current head. Use the `address-feedback` skill.

| Metric | Threshold | Tool |
| --- | --- | --- |
| GoblinCore line coverage | 90% | `swift test`, llvm-cov |
| Cyclomatic complexity | 10 per function | SwiftLint |
| Lint and format | No warnings | SwiftLint, swift-format |
| Module boundaries | No violations | SwiftLint custom rules |

Fix the cause. No lint suppressions, no skipped tests, no lowered thresholds, no retries. A flaky test is worse than no test.

## Commands

Run them from the repository root.

```bash
./scripts/check-all.sh       # the gate, before each commit
./scripts/format.sh --fix    # format the Swift code
./scripts/lint.sh            # SwiftLint
./scripts/test.sh --coverage # GoblinCore's tests
./scripts/make-project.sh    # the Xcode project (Mac)
./scripts/test-app.sh        # build, draw every widget, open the app (Mac)
```

## Layout

```text
Sources/GoblinCore   what a widget shows, the server calls, the sign-in rules (Foundation only)
Sources/GoblinLook   drawings, lettering and layouts
Sources/GoblinLive   Keychain, App Group and network
App/                 the app, the widget extension and project.yml (XcodeGen)
art/                 the shared drawing code and colors
```

Put logic in GoblinCore, where it can be tested without a Mac. Commits follow Conventional Commits.
