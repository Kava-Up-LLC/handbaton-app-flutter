<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://assets.appambit.com/logo-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="https://assets.appambit.com/logo-light.svg">
  <img src="https://assets.appambit.com/logo-light.svg" alt="AppAmbit" width="280">
</picture>

<br><br>

<img src="assets/branding/icon.png" alt="Handbaton icon" width="96">

# Handbaton — shift change without "nobody told me" (Flutter)

**The person leaving writes a handoff, the team gets a notification, the person coming in taps Received, pending
items carry over until someone closes them, and the manager sees every handoff nobody confirmed. Database, Cloud
Code, Push and Analytics on [AppAmbit](https://appambit.com) — no server of your own, no login.**

App **06 / 07** of the *7 apps in 7 days* series — built with **one prompt**.

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)
![Backend](https://img.shields.io/badge/backend-AppAmbit%20Cloud%20Code-16A085)
![Push](https://img.shields.io/badge/push-AppAmbit-8E44AD)
![Tests](https://img.shields.io/badge/tests-48%20app%20%2B%2024%20cloud-27AE60)

[![Facebook](https://img.shields.io/badge/Facebook-AppAmbit-1877F2?logo=facebook&logoColor=white)](https://www.facebook.com/profile.php?id=61583377906035)
[![Instagram](https://img.shields.io/badge/Instagram-@appambit-E4405F?logo=instagram&logoColor=white)](https://www.instagram.com/appambit/)
[![YouTube](https://img.shields.io/badge/YouTube-@AppAmbit-FF0000?logo=youtube&logoColor=white)](https://www.youtube.com/@AppAmbit)

</div>

---

## Contents

- [What this is](#what-this-is)
- [Built with one prompt](#built-with-one-prompt)
- [Quick start](#quick-start)
- [Backend setup (AppAmbit)](#backend-setup-appambit)
- [How AppAmbit drives the app](#how-appambit-drives-the-app)
- [How it is put together](#how-it-is-put-together)
- [What's included](#whats-included)
- [Make it yours](#make-it-yours)
- [Checks](#checks)
- [Troubleshooting](#troubleshooting)
- [What the agent did](#what-the-agent-did)
- [Learn more](#learn-more)
- [Follow AppAmbit](#follow-appambit)

## What this is

At shift change the notes live in a notebook, a group chat or someone's head, and the next person finds out too late.
**Handbaton** makes the handoff a thing someone has to confirm:

- **One business, joined with a code.** Ana creates "Corner Café" and gets a code like `4PK 3UT`; the rest of the
  team joins with it as **Staff** or **Manager**. No accounts: the phone identifies itself.
- **Write a handoff in seconds:** from shift → to shift, a note, pending items and an **Incident** switch.
- **Everyone gets "New handoff from Ana"** — on iPhone and Android.
- **The next person taps Received.** Name and time are saved once, and the writer sees "Received by Marta · 11:12 am".
- **Pending items carry over** to the next shifts until someone closes them ("2nd shift").
- **The manager sees Received / Not received** and gets a notification when nobody confirmed a handoff in time.
- **Online only:** lists refresh every 5 seconds; a failure shows "No connection" with Retry.

<div align="center">

| Handoffs | Write a handoff | Handoff detail |
|:---:|:---:|:---:|
| <img src="design/captures/handoffs.png" alt="Handoffs" width="230" /> | <img src="design/captures/write.png" alt="Write a handoff" width="230" /> | <img src="design/captures/detail.png" alt="Handoff detail" width="230" /> |
| *Received or not, at a glance.* | *Note, pending items, incident.* | *What the next shift must know.* |

</div>

> Real captures from the iOS simulator. Design: **"Shift baton"** — each shift has its color and the handoff is a
> baton passed from one to the next. All approved screens in [`design/screens/`](design/screens/), the rules in
> [DESIGN.md](DESIGN.md).

## Built with one prompt

The whole app — backend, app, push, tests and a real run on two phones — was built with **one prompt** sent to a
coding agent (Claude Code) with the **AppAmbit MCP** connected. It's in **[`prompts.md`](prompts.md)**, ready to paste:

| Step | Where | What it builds |
|---|---|---|
| 0 | By hand | The AppAmbit apps and their keys in `.env`, Firebase `google-services.json`, push credentials |
| 1 | Agent + AppAmbit MCP + Flutter | Everything: backend, the app, push, tests, the real test on two phones |

## Quick start

**Prerequisites:** Flutter with Dart `^3.11`, Xcode and/or Android Studio, an
[AppAmbit account](https://appambit.com) with **Database**, **Cloud Code** and **Push** enabled, and a Firebase
project (Android push only).

```bash
git clone <your fork> handbaton && cd handbaton
cp .env.example .env     # fill in both App Keys
flutter pub get
flutter run
```

`.env` (git-ignored, never commit it):

```
APPAMBIT_IOS_APP_KEY=<your iOS app key>
APPAMBIT_ANDROID_APP_KEY=<your Android app key>
```

Branches: `main` = the Flutter scaffold, untouched · `develop` = all the work.

### Push credentials (by hand, once)

- **Android:** in Firebase add an Android app with your package, download `google-services.json` to `android/app/`
  (git-ignored) and upload the service account JSON to your Android app in AppAmbit. See AppAmbit's
  [FCM requirements](https://docs.appambit.com/push-notifications/fcm-requirements/).
- **iOS:** create an App ID with **Push Notifications** for your bundle id, and an APNs key (**Sandbox &
  Production**). Upload the `.p8` to your iOS app in AppAmbit with its Key ID, Team ID and bundle id.

## Backend setup (AppAmbit)

Paste the prompt in [`prompts.md`](prompts.md) with the AppAmbit MCP connected and the agent creates all of this.

### Database — `HandbatonDb`

Linked to **both** apps, so an iPhone and an Android phone see the same business. Run
[`cloud_functions/schema.sql`](cloud_functions/schema.sql) once: 4 tables (`businesses`, `members`, `handoffs`,
`pending_items`) and 2 indexes. It is safe to run again (`IF NOT EXISTS`).

### Cloud Code

Six functions, deployed **the same way to both apps**, each with an HTTP trigger whose slug is its name. Full contract
and set-up steps in **[cloud_functions/README.md](cloud_functions/README.md)**.

| Function | Does |
|---|---|
| `business` | Create a business (gets a code), peek at one by code, join it, or read it |
| `handoff` | Write a handoff and notify the team, list handoffs (runs the overdue check first), read one |
| `receive` | Received — one conditional update, so two phones at once can't both win |
| `items` | Open pending items, the ones closed in the last 24 h, close one |
| `check_overdue` | Alerts every manager once when a handoff was not received in `ALERT_MINUTES` |
| `notify` | The relay that pushes the other platform's phones. Needs `RELAY_SECRET`; phones never call it |

- **Push across platforms.** `ctx.appambit.push` only reaches phones of the app the function runs in. So the
  function pushes its own platform directly, and calls the other app's `notify` with `RELAY_SECRET` for the rest.
- **Env per function:** `PLATFORM` (`ios` / `android`), `ALERT_MINUTES` (spec: 30), and the secrets `OTHER_APP_KEY`
  and `RELAY_SECRET` on `handoff`, `check_overdue` and `notify`.
- **Lazy overdue check.** `check_overdue` also has a 5-minute schedule, but `handoff list` runs the same check first,
  so the manager is alerted even when the schedule doesn't fire.
- `_shared.mjs` + `parts/<name>.mjs` are the source; run `node cloud_functions/make.mjs` to build the six deployable
  files. Never edit the generated files by hand.

## How AppAmbit drives the app

```
Ana (iPhone)  ──► handoff create ─► handoffs + pending_items
                                    ├─► push iOS team         "New handoff from Ana: Night → Morning · Incident"
                                    └─► notify (Android app) ─► push Android team

Marta         ──► receive ─────────► received_by, received_at (once)  ──► "Received by Marta · 11:12 am"

Nobody taps Received in ALERT_MINUTES
              ──► check_overdue / handoff list ─► 🔔 every manager, once
                                                  "Night → Morning was not received"
```

## How it is put together

```
lib/
├── main.dart            dotenv → AppAmbit SDK → push → runApp
├── app.dart             Start or the business; Handoffs · + · Open items under the floating tab bar
├── core/                theme tokens, shifts, roles, the business code, the 5-second poller, shared widgets,
│   └── appambit/        …and the only place that touches the AppAmbit SDK (cloud, push, analytics, diagnostics)
└── features/            start · handoffs · items
                         views → controllers (ChangeNotifier) → repositories → core/appambit
```

No state-management package: controllers extend `ChangeNotifier` and views rebuild with `ListenableBuilder`. The
handoff rules (a draft, who can receive, the result of Received) are plain Dart and tested without widgets.

Things that came out of running it on real phones:

- **A Send or Received repeated after a timeout is safe.** The phone sends its own `handoff_id`, so a second Send
  returns the saved handoff without pushing again; a second Received from the same phone answers `ok`.
- **One database round trip per list.** `handoff list`, `handoff get` and `business get` read everything in one
  `ctx.appambit.batch`, and repeatable calls are sent once more after a 10 s quick timeout. Writing a handoff and
  creating a business are never sent twice.
- **Reloads never stack.** The 5-second poller skips a tick while the last one is still running.
- **"Sent to N people" comes from the cloud,** counted when the handoff is sent, not from the phone's member list.
- **A notification that launches the app opens that handoff,** not just the list.

## What's included

| Area | Where |
|---|---|
| Start, create a business (code + role), join with a code | `lib/features/start/` |
| Handoffs: "For you" with Received, Today / Earlier, the manager's Not received filter; write a handoff; detail | `lib/features/handoffs/` |
| Open items carried over, with "2nd shift" | `lib/features/items/` |
| AppAmbit Cloud Code, Push, Analytics and diagnostics (long-press the business name for a test crash) | `lib/core/appambit/` |
| Shift baton theme and shared widgets | `lib/core/theme/`, `lib/core/widgets/` |
| Figtree (OFL) and the app icon | `assets/` |
| Cloud Code sources, schema and tests | `cloud_functions/` |

## Make it yours

- **App keys** — your own, in `.env`.
- **Alert time** — `ALERT_MINUTES` on the functions (30 in the spec).
- **App name** — `ios/Runner/Info.plist` (`CFBundleDisplayName`) and `android/app/src/main/AndroidManifest.xml`
  (`android:label`).
- **Bundle id / applicationId** — `com.kavaup.handbaton` (change it with `dart run change_app_package_name:main
  <new.id>`). It must match your Firebase app and your APNs App ID.
- **Icon** — replace `assets/branding/icon.png` and `icon_foreground.png`, then run `dart run flutter_launcher_icons`.

## Checks

```bash
flutter analyze                                  # no issues
flutter test                                     # 48 unit and widget tests
node --test cloud_functions/handbaton.test.mjs   # 24 cloud tests against in-memory SQLite
```

The cloud tests run two fake AppAmbit apps that share one database, so they cover the relay, two Received at the same
time (exactly one wins) and two overdue checks at the same time (managers alerted once).

## Troubleshooting

| Symptom | Fix |
|---|---|
| Only one platform gets the push | The six functions must be in **both** apps, each with its own `PLATFORM`, and `OTHER_APP_KEY` / `RELAY_SECRET` set. |
| No push on iOS | The bundle id needs an App ID with Push, and the APNs key must be **Sandbox & Production**. Relaunch the app after fixing it so it registers again. |
| No push on Android after a force stop | Android doesn't deliver to a force-stopped app until it's opened again. |
| The overdue alert never comes | The schedule may not fire; the check also runs on every `handoff list`, so it comes on the next refresh. |
| "No connection" now and then | Two database calls at the same time can stall in AppAmbit; see [cloud_functions/README.md](cloud_functions/README.md). Retry works. |

## What the agent did

| AppAmbit | Handbaton app |
|---|---|
| 1 database (`HandbatonDb`) linked to 2 apps: 4 tables, 2 indexes | 14 approved screens built in Flutter, iOS and Android |
| 6 Cloud Code functions × 2 apps, HTTP triggers, 1 schedule | Create / join with a code, write, Received, open items, manager view |
| Env and secrets set through the MCP, never printed | Push: new handoff and overdue alert, tap opens the handoff |
| Cross-platform push relay (`notify`) | Analytics events, test crash, "No connection" with Retry |
| 24 cloud tests on in-memory SQLite | 48 unit and widget tests, real run on an iPhone and an Android phone |

## Learn more

- [prompts.md](prompts.md) — the one prompt the app was built with
- [cloud_functions/README.md](cloud_functions/README.md) — every function's contract and what the real test showed
- [DESIGN.md](DESIGN.md) · [design/screens/](design/screens/) — the look
- [AGENTS.md](AGENTS.md) — rules for coding agents
- [AppAmbit](https://appambit.com) · [AppAmbit docs](https://docs.appambit.com) · [Flutter docs](https://docs.flutter.dev)

## Follow AppAmbit

New apps every week, built on AppAmbit with an AI agent:

- **Facebook** — [facebook.com/AppAmbit](https://www.facebook.com/profile.php?id=61583377906035)
- **Instagram** — [@appambit](https://www.instagram.com/appambit/)
- **YouTube** — [@AppAmbit](https://www.youtube.com/@AppAmbit)

---

<div align="center"><sub>Built with Flutter + AppAmbit. One prompt, a real app with a backend.</sub></div>
