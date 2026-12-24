# Decisions

## One repo and one app for all eight widgets (December 23, 2026)

iOS widgets ship inside an app, and one app can hold all eight. They share the drawings, the lettering and the sign-in code. In eight server repos, the same Swift would be copied eight times.

## A native app, not the alternatives

| Way | What it gives | Why not |
| --- | --- | --- |
| Native app with WidgetKit | All eight, the exact look, Home and Lock Screen | Chosen. Needs a Mac with Xcode and an Apple Developer team. |
| Widgets made in the Claude app | Quick, and signed in through his connectors | They can't read health or fitness connectors, which rules out Iron, Macro and Mood, and they can't use Baloo 2. |
| Scriptable | No Mac needed | Another app to install, and the sign-in would live in a script on the phone. |

## Private goblins show counts at most

A Home Screen is seen by whoever is near it. Freedom, Mood and Gumption show counts on the Home Screen and only their picture on the Lock Screen. Geoff allowed Freedom's titles in a chat dashboard. That choice didn't mention widgets, so titles stay out here until he says so.

`PrivacyFilter` works from a list of what may show. The app never decodes titles, asks or Mood's wheel, and filters again before it saves.

StandBy and Today View show the Home Screen sizes, also on a locked iPhone. iOS isn't told to offer the private goblins in StandBy, but anyone can place them there. "Just the goblin" in Edit Widget hides their counts everywhere.

## No motion, and no button

iOS doesn't run looping motion in a widget, so the float from the dashboards is left out. Tapping a widget opens its goblin in the app.

## Yesterday's number is not today's

Macro, Iron and Habit are about today. At midnight their widgets go back to a picture with "A fresh day" until a new answer comes. The other five drop their numbers after a day without an answer.

## How often they look

Every 30 minutes after an answer, and 15 minutes after a try that failed for lack of a network. If a goblin isn't ready or doesn't let the app read, 3 hours, and 6 while nobody is signed in. Connecting in the app looks at once. iOS gives each widget a daily budget and may wait longer.
