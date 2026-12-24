# Troubleshooting

- **A picture is blank or a drawing is missing.** Run `node scripts/export-art.mjs`, then `./scripts/test-app.sh`.
- **The Xcode project is gone or out of date.** It isn't kept in Git. Run `./scripts/make-project.sh`.
- **Xcode can't sign the app.** Put `DEVELOPMENT_TEAM = ` and your team ID in `App/Config/Local.xcconfig`.
- **A widget says "Open to connect".** Nobody has signed in to that goblin in the app, or its sign-in ended.
- **A widget says "Back in a bit".** It is signed in but has no answer yet. The goblin's server may not have its dashboard tool.
- **A gate fails.** Fix the cause. Don't lower a threshold, disable a rule or skip a test.
