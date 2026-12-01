# AGENTS.md — handbaton_app (Handbaton)

Guide for any coding agent (Claude Code, Codex, Cursor…) working in this repo. Read it first.
Behavioral guidelines in the parent `../CLAUDE.md` (apps_cms) apply here too: think first, keep it simple,
touch only what you must, verify.

## What this is

Handbaton — shift change without "nobody told me". The person leaving writes a handoff (note, pending items,
incident); the team gets a notification; the person coming in taps **Received**; pending items carry over until closed;
the manager sees every handoff and gets an alert when nobody confirmed in 30 minutes.
A Flutter app (iOS + Android) on AppAmbit: Database, Cloud Code (HTTP + schedule), Push, Analytics and crash reports.
App 06 of the "7 apps in 7 days" series.

## Source of truth

| File | Defines |
|---|---|
| **`docs/tech/handbaton/tech_handbaton.md`** | Everything: scope (6 features, nothing more), rules, data model, the cloud functions, push across two apps, the 30-minute check, folder structure, how state works, screens, acceptance criteria, risks. |
| `docs/tech/handbaton/hus_handbaton.md` | The user stories with Given/When/Then acceptance criteria. |
| `DESIGN.md` + `design/screens/*.png` | The look: tokens, components and the 14 approved screens. Open the PNGs before building a screen. |
| `prompts.md` | The one prompt the app is built with. |

Build only what the spec describes. If something is missing or unclear, ask — don't invent features.

## Hard rules

1. **No state-management packages** (`provider`, `riverpod`, `bloc`, `get_it`, `mobx`…). Controllers extend
   `ChangeNotifier`; views use `ListenableBuilder`. **No `setState` for app data** (spec §7.2).
2. **No other packages** than the ones in spec §3 without asking.
3. All AppAmbit SDK calls (core and push) live in `lib/core/appambit/`. Views never touch the SDK.
4. **The phone never writes to the database.** Everything goes through Cloud Code with the `device_id`; a function
   only touches a business the device is a member of.
5. **Received once** and **alert once** are decided in the cloud by one conditional `UPDATE` each (spec §6). Never
   check-then-write from the phone.
6. **Push across two apps** uses the relay in spec §4.1 (`notify` + `RELAY_SECRET` + `OTHER_APP_KEY`). Phones never
   call `notify`.
7. Online only: no cache, no queue, no sync-later. Network failure → "No connection" banner + Retry.
8. Screens in English. No login, no accounts. No chat, scheduling, payroll or clock-in (out of scope).
9. **Never print, paste, log or commit** App Keys, `.env`, `google-services.json`, the Firebase service account, the
   APNs `.p8` or `RELAY_SECRET`. `.env` is already filled; read it only through `flutter_dotenv` (or, to set Cloud Code
   secrets with the MCP, read the value without echoing it).
10. Work on branch **`develop`**. Never commit to `main`. Commit at the end of each part of the prompt, clear messages.
    `docs/` is local only (git-ignored) — never force-add it.
11. In UI copy, comments for the video and summaries, don't say "server" — say "AppAmbit" or "the cloud".
12. Design: match `DESIGN.md` and `design/screens/`. Tokens live in `lib/core/theme/`, never hard-coded in views.
    Figtree and the app icon are already in `assets/`; don't download others.
13. App id: change it with `change_app_package_name`; icons with `flutter_launcher_icons` — not by hand.
14. Test crash: long-press the business name on the Handoffs tab → `AppAmbitSdk.generateTestCrash()` (spec §10).

## Commands

```bash
flutter pub get
flutter analyze
flutter test
node --test cloud_functions/*.test.mjs
flutter run -d <device>          # flutter devices
flutter build apk --debug
flutter build ios --debug --no-codesign
```

## Reference code (read, don't copy blindly)

- `../app_shoplist/cloud_functions/` — **the push relay between the iOS and the Android app** (`start_shopping.mjs`,
  `notify_members.mjs`), consumer ids, push timing notes.
- `../rushagram_app/cloud_functions/` and `../porchtill_app/cloud_functions/` — Cloud Code contract, `fake_ctx.mjs`,
  tests against in-memory SQLite, schedule triggers, one conditional `UPDATE` for races.
- `../rushagram_app/lib/core/appambit/` and `lib/main.dart` — SDK start with per-platform keys, push start and
  permission, opened listener, error mapping, test crash. `../rushagram_app/prompts.md` — the push setup that works.

Take the SDK knowledge and the patterns, not their features.

## At the end

End with a short table: **What the agent did** — one column for **AppAmbit**, one for **the Handbaton app** — in plain
words, with counts (tables, functions, screens, tests, pushes). It goes on screen in the video.
