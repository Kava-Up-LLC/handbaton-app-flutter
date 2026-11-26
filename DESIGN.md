# DESIGN.md — Handbaton · "Shift baton"

The look of Handbaton. Approved on 2026-11-26. Match it; don't redesign it.

- **Screens to copy:** `design/screens/*.png` (390×844 pt, rendered at 2x). They are the source of truth for layout.
  If this file and a screen disagree, the screen wins — and say so.
- **Live canvas:** https://claude.ai/artifact/843sjCFdMWquUdHeZ5WGDz
- **App icon:** `assets/branding/icon.png` (iOS + Android legacy) and `assets/branding/icon_foreground.png` (Android
  adaptive foreground, background `#2F5BD8`). Logo 1 "Sello de recibido": a round rubber stamp with a yellow check.
- Sample data in the screens (Corner Café, Ana, Luis, Marta, the freezer…) is only for the mockups.

## 1. Idea

A shift change is a relay: one person passes the baton, the next one takes it. Every handoff carries a **shift baton**
— two colored dots and an arrow, "● Night → ● Morning" — so you see which change it is without reading. The one action
that matters, **Received**, is big and blue; the one thing a manager must not miss, **Not received**, is red. White
cards on a light blue-grey background, a floating pill tab bar, nothing loud. No green as a main color (earlier apps
used it), no black.

## 2. Color

| Token | Hex | Use |
|---|---|---|
| `bg` | `#EEF1F6` | Screen background. |
| `surface` | `#FFFFFF` | Cards, rows, inputs, tab bar, round buttons. |
| `ink` | `#161B26` | Main text; outline buttons ("Join with a code"); selected shift/role border. |
| `muted` | `#545C6B` | Secondary text, inactive icons. |
| `line` | `#D9DFEA` | Dividers, outlines of unselected chips/tiles, inactive tab circles. |
| `primary` | `#2F5BD8` | **Primary actions only**: main buttons, `+`, **Received**, links like "+ Add pending item". White on it 5.0:1. |
| `primaryText` | `#2247AE` | Blue text on light ("Received by…" chips). |
| `primaryTint` | `#E3EAFB` | Received chips/line, selected role tile, icon circles. |
| `deep` | `#1E3FA0` | Active tab pill, snackbar, Share / Retry buttons. |
| `morning` | `#F2B33D` | Morning shift dot; "For you" card ring; the logo check. |
| `afternoon` | `#E9795A` | Afternoon shift dot. |
| `night` | `#7A4FC4` | Night shift dot. |
| `alert` / `alertTint` | `#C23A2E` / `#FBE5E2` | **Not received**, **Incident**, No connection icon. Text on tint: `#8C2219`. |
| `waiting` / `waitingTint` | `#8A5A00` / `#FCEFD2` | "Waiting" chip, "2nd shift" chip, "Your shift starts" label. |

One shadow for cards and floating things: `0 6 20 rgba(22,27,38,0.06)`.

## 3. Type

**Figtree**, bundled in `assets/fonts/` (Regular 400, Medium 500, SemiBold 600, Bold 700, ExtraBold 800; OFL,
`assets/fonts/OFL.txt`). Tabular figures for times and codes.

| Style | Size / weight | Where |
|---|---|---|
| `display` | 32 / 800, -0.5 letter spacing, 1.12 | Start title. |
| `code` | 46 / 800, 6 letter spacing | Business code on "Business created". |
| `title` | 22–26 / 800 | Business name, Open items title, empty state. |
| `navTitle` | 19 / 700 | Centered title on pushed screens. |
| `baton` | 15–20 / 700 | Shift baton text (15 in lists, 18 on the For you card, 20 on detail). |
| `body` | 16–17 / 500–700 | Notes (16/400–500, 1.45 line height), item text, buttons (17/700). |
| `small` | 13–14 / 500–700 | "From Ana · 6:52 am", chips, counts. |

Sentence case. No ALL CAPS.

## 4. Shape and spacing

- Side padding **20**. Gap between cards **10**, between sections **12–22**.
- Radius: cards **20–24**, inputs and rows **18**, code boxes **14**, chips and pills fully round.
- Shift dots: 16 in lists, 22 on the For you card and detail, 12 in the shift picker.
- Tap targets ≥ 44×44. Content scrolls under the floating tab bar: leave 110 of bottom padding.

## 5. Components

| Component | Spec |
|---|---|
| **Tab bar** | Floating white pill, left/right 40, bottom 22 + safe area, height 68, radius 34. Three slots: **Handoffs · + · Open items**. Active = `deep` pill 48 high with white icon + label; inactive = 46 circle with 1.5 `line` border and `muted` icon; middle = 52 `primary` circle with white `+` → Write a handoff. |
| **Header** | Business name (22/800) + code chip below it (`line` border, copy icon, tap = copy) + role ("Manager" / "Staff", 13 `muted`). Right: overlapping member avatars (30, initial, "+3"). |
| **Shift baton** | `●` From · arrow icon (`muted`) · `●` To, text `ink` 700. Dot colors = the shift tokens. |
| **Handoff card** | White, radius 20, padding 14/16: baton + status chip on the first line; "From Ana · 6:52 am" 13 `muted`; optional note (2 lines, ellipsis); chips row (Incident, "2 pending"); "Received by…" chip on its own line. Highlight ring 2px: `primary` (my waiting handoff), `alert` (not received). |
| **For you card** | Radius 24, 2px `morning` ring + shadow: "Your shift starts · Morning" (13/700 `waiting`), baton 18, from line, full note, chips, full-width **Received** button (56, `primary`, check icon). |
| **Status chips** | 28 high, round: Waiting (`waitingTint`, `waiting`, clock icon) · Received by Ana · 10:09 pm (`primaryTint`, `primaryText`, check) · Not received (`alertTint`, `alert`, warning) · Incident (same red). |
| **Received line** | After confirming: 52 high, radius 16, `primaryTint`, check + "Received by Luis · 7:04 am" 16/700 `primaryText`. |
| **Snackbar** | `deep`, radius 18, 56 high, above the tab bar, white text with a bold first part: "**Sent to 4 people.** Waiting for Morning." / "**Received.** Ana and Marta can see it." 4 seconds. |
| **Shift picker** | Label "From" / "To" (14/700 `muted`), three 44-high pills with dot + name; selected = 2px `ink` border. |
| **Pending row** | 26 checkbox (radius 8, 2px `#AEB6C6`; done = filled `primaryText` with white check) + text 16/500; done = struck through `muted` + who closed it. |
| **Open item row** | White card, radius 18: 28 checkbox · text 16/600 · "Night → Morning · Ana" 13 `muted` · "2nd shift" chip (`waitingTint`). |
| **Incident switch** | White row: red tinted circle with warning icon, "Incident" + "Something important happened", switch (on = `alert`). |
| **Incident note** (detail) | `alertTint` box, radius 18, warning icon, "Incident: …" 15/600 `#8C2219`. |
| **Role tiles** | Two tiles side by side: "Staff — Writes and receives handoffs", "Manager — Also sees every handoff". Selected = 2px `primary` border + `primaryTint`. |
| **Code boxes** | 6 boxes 46×58, radius 14, 3 + gap + 3. Focused box 2px `ink`. |
| **Primary button** | Full width minus 20+20, 56 high, `primary`, white 17/700, fixed at the bottom of pushed screens. |
| **Filter chips** (managers) | All · 14 / Not received · 1. Selected = `deep` fill, white text. |
| **Alert banner** | White card, `alertTint` icon circle with wifi-off, "No connection" + "Handoffs need internet to send and confirm.", `deep` **Retry**. Skeletons below. |

Icons: the built-in `Icons.*_rounded` set: history, add, checklist, arrow_back_ios_new, arrow_forward, check,
content_copy, ios_share, warning_amber, schedule, notifications, wifi_off, person, storefront, description. Size 18–22.

## 6. Screens

| # | File | Screen | Key points |
|---|---|---|---|
| 1 | `01_start.png` | Start | Tilted handoff card with a baton and a Received pill, "Pass the shift. Know it was read.", **Create a business** / **Join with a code**. |
| 2 | `02_create_business.png` | New business | Business name, Your name, Your role (Manager selected), **Create business**. |
| 3 | `03_business_created.png` | Business created | Big code with Copy / Share, you in the member list, note about joining, **Go to handoffs**. |
| 4 | `04_join.png` | Join a business | 6 code boxes, business card found, Your name, Your role (Staff selected), **Join Corner Café**. |
| 5 | `05_handoffs_empty.png` | Handoffs, none yet | Baton pill, "No handoffs yet", **Write a handoff**. |
| 6 | `06_write_handoff.png` | New handoff | From / To pickers, Note, Pending (+ Add pending item), Incident switch, **Send handoff**. |
| 7 | `07_handoff_sent_waiting.png` | Sent | My card with the `primary` ring and "Waiting", snackbar "Sent to 4 people. Waiting for Morning." |
| 8 | `08_incoming_tap_received.png` | For you | The For you card with **Received**; Earlier below. |
| 9 | `09_handoff_detail.png` | Handoff | Baton, incident box, note, pending items (one closed), **Received**. |
| 10 | `10_received.png` | Received | "Received by Luis · 7:04 am" line, snackbar. |
| 11 | `11_open_items.png` | Open items | Items carried over with "2nd shift" / "3rd shift", one closed. |
| 12 | `12_manager_history.png` | Manager | Filter chips, the red **Not received** card on top ("nobody confirmed in 37 min"), the rest received. **The key moment.** |
| 13 | `13_notifications.png` | Notifications | Lock screen: the manager alert and "New handoff from Ana". System UI — for reference only. |
| 14 | `14_no_connection.png` | No connection | Alert banner + skeletons. Same banner on every screen. |

## 7. Motion and feel

- **Received**: the button turns into the Received line (200 ms cross-fade) with a light haptic.
- A handoff turning **Not received** slides to the top of the manager list in red; no sound, no shake.
- Lists refresh quietly (no spinner) every 5 seconds; first load uses skeletons.

## 8. Copy

Plain English, short. Buttons say what happens: "Create business", "Join Corner Café", "Send handoff", "Received",
"Retry". Errors say what happened and what to do. Never "server" — say "AppAmbit" or "the cloud".
