# Goblin widgets

Home Screen and Lock Screen widgets for the eight Workshop goblins, in one small iPhone app.

Each widget shows one goblin peeking over a big bubble with its number, in the look that Geoff picked for the goblin dashboards. It needs iOS 26 or later.

## What each one shows

| Goblin | Big bubble | Small bubbles | On the Lock Screen |
| --- | --- | --- | --- |
| Macro | Calories today | Protein, carbs, fat | The same number |
| Iron | Lifts done | Three lifts | The same number |
| Habit | Habits done today | Three habits | The same number |
| Mood | Check-ins this week | None | Only the goblin |
| Gumption | Streak | Easy, medium and hard asks | Only the goblin |
| Freedom | Moments waiting | Noted, under way, checked off | Only the goblin |
| Shoppin' | Things on the list | Thinking, waiting, ready | The same number |
| Wavelength | Phase | Three words | The same phase |

Freedom, Mood and Gumption never show a title, an ask or a feeling, in any size. To change how much one widget shows, touch and hold it, tap **Edit Widget** and pick **Automatic**, **Numbers** or **Just the goblin**.

## Put it on your iPhone

You need a Mac with Xcode 26 or later and your Apple Developer team.

1. Run `scripts/make-project.sh`.
2. Make `App/Config/Local.xcconfig` with one line, `DEVELOPMENT_TEAM = ` and your team ID.
3. Open `App/GoblinWidgets.xcodeproj`, pick your iPhone and press Run.
4. In the app, swipe to a goblin and tap **Connect**.
5. Touch and hold the Home Screen, tap **Edit**, then **Add Widget**, and search for Goblins.

Until the two parts below are live, step 4 says that the goblin couldn't connect, and the widgets show only their pictures.

## What it waits for

- **The dashboard tools.** Each goblin's server needs its read-only `*_show_dashboard` tool.
- **The sign-in clients.** creekmasons-auth needs a read-only client for each goblin at `/oauth/clients/<goblin>-widgets.json`. See [the sign-in notes](docs/sign-in.md).

## How it is built

- `Sources/GoblinCore`: what shows and what doesn't, the server calls and the sign-in rules. It uses no Apple UI framework, so its tests run on Linux.
- `Sources/GoblinLook`: the drawings, the lettering and every layout.
- `Sources/GoblinLive`: the Keychain, the App Group and the network.
- `App`: the app's screens and the widget extension, both thin.
- `art/art.js`: the shared drawing code. `node scripts/export-art.mjs` writes it into the asset catalog.

`scripts/check-all.sh` is the gate: formatting, lint, module boundaries, and the core tests with their coverage. On a Mac, `scripts/test-app.sh` also builds the app and draws every widget into `out/pictures`. [Decisions](docs/decisions.md) has the reasons.

```bash
brew install swift-format swiftlint pre-commit
pre-commit install
```

The repository was set up with [Start Green Stay Green](https://github.com/Geoffe-Ga/start_green_stay_green). Each pull request gets a Claude review that ends in a verdict, and the `address-feedback` skill takes it from there.

## Lettering

Baloo 2, copyright the Baloo 2 Project Authors, under the [SIL Open Font License](Sources/GoblinLook/Resources/Fonts/OFL.txt).
