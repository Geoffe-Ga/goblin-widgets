# Quality standards

| What | Threshold | Checked by |
| --- | --- | --- |
| Line coverage of GoblinCore | 90% | `./scripts/test.sh --coverage` |
| Cyclomatic complexity | 10 per function | `./scripts/lint.sh` |
| Lint and format | No warnings | `./scripts/lint.sh`, `./scripts/format.sh --check` |
| Module boundaries | No violations | `./scripts/architecture.sh` |
| Every widget draws, by day and at night | All eight | `./scripts/test-app.sh` |

GoblinLook and GoblinLive need iOS, so the coverage number leaves them out. The simulator tests draw every widget with the real views. Nothing tests the Keychain or a live sign-in yet: that needs a signed build on an iPhone.

There is no mutation testing tool for Swift in this setup. When you add a rule to GoblinCore, break it by hand once and see a test fail.
