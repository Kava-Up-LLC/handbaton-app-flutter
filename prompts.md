# The prompt behind Handbaton

Handbaton is shift change without "nobody told me". The person leaving writes a handoff, the next person confirms they
read it, pending items carry over, and the manager sees any handoff nobody confirmed.

> *As someone who works in shifts, I want to leave my handoff notes so the next person has to confirm they read them,
> so nothing gets lost; and as the manager, I want to see which handoffs were never confirmed.*

The app is built with **one prompt** sent to a coding agent (Claude Code) with the **AppAmbit MCP** connected.

| Step | Where | What it builds |
|---|---|---|
| 0 | By hand (done) | The AppAmbit apps and their keys in `.env`, `google-services.json`, push credentials |
| 1 | Agent + AppAmbit MCP + Flutter | Everything: backend, the app, push, tests, the real test on two phones |

---

## 0. By hand (done 2026-11-26)

1. AppAmbit: **Handbaton - App - iOS** and **Handbaton - App - Android**. Both App Keys are in `.env` (git-ignored). ✅
2. Firebase: Android app `com.kavaup.handbaton`; `android/app/google-services.json` is in place (git-ignored). ✅
   Service account uploaded to **Handbaton - App - Android**. ✅
3. iOS push: APNs `.p8` (same team key as Grocelet/Rushagram) + Key ID + Team ID uploaded to **Handbaton - App - iOS**
   (Sandbox & Production), bundle id `com.kavaup.handbaton`. ✅

Record the terminal while the prompt is pasted (1 s still before, paste, Enter, 5 s after). It goes in the video.

---

## 1. The prompt

```text
Build Handbaton, a shift handoff app for iPhone and Android, on AppAmbit, from start to finish.
Use the AppAmbit MCP (call get-started-tool first) with the apps "Handbaton - App - iOS" and
"Handbaton - App - Android". Follow AGENTS.md, docs/tech/handbaton/tech_handbaton.md,
docs/tech/handbaton/hus_handbaton.md, DESIGN.md and the screens in design/screens/ (open them).

The idea: a team that works in shifts shares one business joined with a code. At the end of a
shift, the person leaving writes a handoff: Night → Morning, a note, pending items and an
Incident switch. Everyone else gets "New handoff from Ana". The person coming in taps Received
(name and time saved, once). Pending items carry over until someone closes them. The manager
sees every handoff as Received / Not received, and gets a notification if nobody confirmed in
30 minutes. No login.

1. SET UP THE APP
- Change the app id to com.kavaup.handbaton on both platforms with the change_app_package_name
  package (dev dependency), display name Handbaton, Android minSdk 24. Keys are already in .env,
  google-services.json is already in android/app.
- App icon from assets/branding with flutter_launcher_icons (adaptive background #2F5BD8).

2. THE BACKEND (AppAmbit)
- First check a schedule trigger fires (tiny test function every few minutes). If it doesn't,
  tell me and keep going with the lazy check (spec §4.2); don't invent another workaround.
- HandbatonDb linked to BOTH apps: businesses, members, handoffs, pending_items (spec §5).
- Cloud Code on both apps, HTTP trigger with the same name: business, handoff, receive, items,
  check_overdue, notify; check_overdue also on a 5-minute schedule. receive and the overdue alert
  are ONE conditional update each. Pushes go to both platforms with the relay in spec §4.1.
  Env & secrets per spec §4: set them with the MCP if you can (never print a key); if not, list
  them at the end and keep going. ALERT_MINUTES = 2 for now.
- Unit tests against a real in-memory SQLite, including two Received at the same time (exactly
  one wins) and two overdue checks at the same time (managers alerted once). Then run it for real
  with test devices and delete the test data.

3. THE APP (Flutter)
- No state-management packages: ChangeNotifier controllers + ListenableBuilder, no setState for
  app data. Every AppAmbit call in lib/core/appambit/. Rules in plain Dart, tested.
- Theme tokens from DESIGN.md in lib/core/theme/. Figtree is already in assets/fonts.
- Start → Create a business (code, role) or Join with a code (name, Staff or Manager). Tab bar:
  Handoffs, + (write a handoff), Open items. Handoffs: the "For you" card with Received, Today /
  Earlier, the manager's All / Not received filter. Handoff detail with pending items. Open items
  carried over with "2nd shift". Every screen matching its PNG. Lists refresh every 5 seconds.
- Long-press the business name calls AppAmbitSdk.generateTestCrash (for the crash demo).
- No internet: "No connection" banner with Retry on every screen. Analytics events from spec §8.

4. PUSH
- appambit_sdk_push_notifications started after the core SDK. Android: Firebase BoM messaging,
  google-services plugin, POST_NOTIFICATIONS, setNotificationsEnabled(true). iOS: Push
  capability, remote-notification background mode, APS_ENVIRONMENT per build config.
- Ask once, after creating or joining. Tapping a notification opens that handoff.

5. PROVE IT
- flutter analyze clean, flutter test and node --test green.
- Real test on a real iPhone and a real Android phone: the Android joins the iPhone's business
  with the code. The iPhone (Ana, Staff) sends Night → Morning with an incident; the Android gets
  the notification. Then the Android (Marta, Manager) waits without confirming: after 2 minutes
  it gets "Night → Morning was not received" and sees it in red on top. Then a second handoff
  the other way, confirmed with Received, shows the name and time on both phones. Trigger the test
  crash on each phone and check it shows up in Diagnostics.

End with a table "What the agent did": AppAmbit | Handbaton app, with counts. Commit on develop.
```
