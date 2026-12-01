# Handbaton · Cloud Code

Six AppAmbit Cloud Code functions behind the app. They are deployed **the same way to both AppAmbit apps**
(**Handbaton App - iOS** and **Handbaton App - Android**), and both apps are linked to one database,
**HandbatonDb**. Because of that, an iPhone and an Android phone see the same business.

| Function | Trigger | What it does |
|---|---|---|
| `business` | HTTP `business` | Create a business (gets a code), peek at one by code, join it, or read it (name, code, me, members). |
| `handoff` | HTTP `handoff` | Write a handoff and notify the team, list handoffs (status + "for me", runs the overdue check first), or read one. |
| `receive` | HTTP `receive` | Received. Saved once with one conditional update. The same phone asking again gets the same answer. |
| `items` | HTTP `items` | Open pending items (carried over), the ones closed in the last 24 h, and close one, once. |
| `check_overdue` | HTTP `check_overdue` + Schedule every 5 min (iOS app) | Alerts every manager once when a handoff was not received in `ALERT_MINUTES`. |
| `notify` | HTTP `notify` | The relay: pushes the members of *this* app's platform. Needs `RELAY_SECRET`. Phones never call it. |

## Files

- `_shared.mjs` holds the helpers every function needs. `parts/<name>.mjs` holds each handler.
- `node cloud_functions/make.mjs` writes the six deployable files (`business.mjs` …). Cloud Code takes one
  file per function, so **edit `_shared.mjs` or `parts/`, never the generated files**.
- `schema.sql` is the HandbatonDb schema. It is safe to run again (`IF NOT EXISTS`).
- `node --test cloud_functions/handbaton.test.mjs` runs 24 tests. They use an in-memory SQLite with the same schema
  and two fake AppAmbit apps that share it. The relay is a fake `fetch` that runs the other app's `notify`.

## Set up

1. Create **HandbatonDb**, link it to both apps, and run `schema.sql`.
2. Create the six functions in **each** app. Use a 30 s timeout for `handoff`, `check_overdue` and `notify`
   (they push), and 15 s for the others. Deploy each generated file, activate it, and add an HTTP trigger whose
   slug is the function name.
3. Set the environment on every function in each app:

   | Key | Where | Value |
   |---|---|---|
   | `PLATFORM` | all six | `ios` in the iOS app, `android` in the Android app |
   | `ALERT_MINUTES` | all six | minutes before "Not received" (spec: 30; tests on devices used 2) |
   | `OTHER_APP_KEY` (secret) | `handoff`, `check_overdue`, `notify` | the App Key of the **other** platform's app |
   | `RELAY_SECRET` (secret) | `handoff`, `check_overdue`, `notify` | one long random value, the same in both apps |

   Never paste an App Key or `RELAY_SECRET` in chat, code, a log or a committed file.
4. Add the `check_overdue` schedule (every 5 minutes) in one app.

## Push across platforms

`ctx.appambit.push` only reaches phones of the app the function runs in. The function that sends a push therefore
pushes its own platform directly. For the other platform, it gets a consumer token from the other app and calls
that app's `notify` with `RELAY_SECRET`. Every push and the relay have a time limit (10 s and 12 s), so a slow push
counts as failed instead of holding the phone's request.

## What the test on real devices showed (2026-11-27)

- **`rows_written` also counts index entries.** A one-row UPDATE of an indexed column reports `2`. A conditional
  update by id "won" when the count is `> 0`, never `=== 1`. The fake database reports `2` per row so the tests
  catch this.
- **A Send or Received repeated after a timeout is safe.** The phone sends its own `handoff_id`, so `create` uses
  `INSERT … ON CONFLICT DO NOTHING RETURNING id` and a second Send returns the saved handoff without pushing again.
  A second Received from the same phone answers `ok`.
- **The Schedule trigger did not fire** in 25 minutes (`check_overdue` only showed manual runs). The overdue alert
  still went out from the lazy check inside `handoff` `list`. It reached the manager on Android through the relay.
- **Two database calls at the same time make AppAmbit stall.** The function waits until its timeout (15–30 s),
  the phone gets HTTP 500, and the dashboard leaves the invocation "running". This was measured with direct HTTP
  calls, with the apps closed and no SDK involved:

  | Test | Calls | Stalled | Median |
  |---|---|---|---|
  | `handoff list`, one at a time | 40 | 0 | 0.9 s |
  | `handoff list`, iOS app + Android app at the same time, every 5 s | 60 | 26 | 3.2 s |
  | `handoff list`, 2 at a time on the iOS app | 30 | 6 | 2.2 s |
  | `business peek` (one SELECT), 2 at a time | 30 | 8 | 1.5 s |
  | `business peek`, one at a time | 15 | 0 | 1.1 s |
  | 2 at a time, no database (answers BAD_INPUT before any query) | 30 | 0 | 0.7 s |

  This is on AppAmbit's side. The app copes: it shows "No connection" with Retry, its next reload tries again,
  reloads never stack, and a repeated Send or Received is safe.
