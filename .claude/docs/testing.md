# Testing

- **Unit tests** use Swift Testing and live in `Tests/GoblinCoreTests`. Pass in the clock, the calendar, the network and the token store. No sleeps, no wall clock, no real network.
- **Pictures** live in `Tests/GoblinLookTests`. They draw each widget with `ImageRenderer` and fail on a blank one. `SNAPSHOT_DIR` says where to keep the pictures.
- **The app test** in `App/GoblinWidgetsUITests` opens each goblin the way a tap on its widget does.

Test what a person would notice: which words show, what stays hidden, what happens offline. Sample data is made up, and never someone's own.
