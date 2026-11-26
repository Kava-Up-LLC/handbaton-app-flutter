# Handbaton

Shift change without "nobody told me". The person leaving writes a handoff, the team gets a notification, the person
coming in taps **Received**, pending items carry over until someone closes them, and the manager sees any handoff that
nobody confirmed — with an alert after 30 minutes.

Flutter (iOS + Android) on **AppAmbit** — Database, Cloud Code, Push, Analytics and crash reports. App 06 of the
"7 apps in 7 days" series.

| File | What |
|---|---|
| `AGENTS.md` | Rules for coding agents |
| `DESIGN.md` · `design/screens/` | The look and the 14 approved screens |
| `prompts.md` | The one prompt the app is built with |
| `assets/` | Figtree (OFL) and the app icon |
| `docs/tech/handbaton/` | Tech spec and user stories (local, not versioned) |

## Setup

1. `.env` holds both AppAmbit App Keys (git-ignored; template `.env.example`).
2. `android/app/google-services.json` is in place (git-ignored).
3. `flutter pub get` · `flutter run`

Branches: `main` = the Flutter scaffold, untouched · `dev` = all the work.
