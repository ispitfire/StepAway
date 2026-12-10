# StepAway v1: scope and 7-day plan (standalone Mac app)

Working name: **StepAway** (placeholder, final name by Day 4).
Ship target: **Tue Dec 15, 2026** (a zip anyone can download). Buffer day: Wed Dec 16.

## Distribution decision

- Not on the Mac App Store. No paid Apple Developer account.
- Signed with your free Apple ID "Personal Team" in Xcode. Not notarized.
- Users install from a zip and approve it once in **System Settings > Privacy & Security > Open Anyway**.
- No App Sandbox, so the app can use the Accessibility permission to lock the keyboard during strict breaks.

## v1 features (Ryan's scope, Dec 10)

**Break timer**
1. One work interval + one break length. States: idle (paused), upcoming, breakActive.
2. Actions: Start/Resume, Pause, Reset, Skip. Sleep/wake between breaks counts as a break and resets the timer. Sleep during a break does not end it.

**Full-screen overlay**
3. One borderless window per display (NSScreen.screens), screen-saver window level, joins all Spaces, countdown shown.

**Strict blocking and skip friction**
4. Skip friction (non-strict): skip unlocks after a delay (default 15 s), optional hold-to-skip (hold 3 s).
5. Strict mode (opt-in): no skip, Dock and menu bar hidden, Cmd-Tab blocked, keyboard + mouse clicks + scrolling blocked via CGEvent tap. Needs Accessibility. The tap re-enables itself if macOS disables it, and is removed when the break ends, the screen locks, or the app quits.
6. No emergency exit in strict mode: Control-Option-Command-E and Cmd-Option-Esc are blocked. Failsafe: if a break overruns by 10 s (the app froze), StepAway kills itself, which frees the Mac.

**Screen lock**
7. One toggle: lock the Mac when a break starts (alongside the overlay, which is waiting after unlock).

**Menu bar and settings**
8. Menu bar shows icon + countdown. Menu: status, Start Break Now, Pause/Resume, Reset Timer, Settings..., Quit.
9. Standard Settings window: work, break, skip delay, hold-to-skip, strict mode, lock screen, launch at login. Saved in UserDefaults.

## Architecture (one file each)

- `BreakTimer`: the single observable timer model (state, countdown, skip friction).
- `EnforcementService`: overlay windows, strict presentation options, input blocking, screen lock.
- `InputLock`: the CGEvent tap. `BreakOverlayView`, `MenuBarMenu`, `SettingsView`: UI. `StepAwayApp`: MenuBarExtra (SwiftUI's NSStatusItem) + Settings scene.

## Out of scope for v1 (say no until after launch)

Micro-break tiers, idle/natural-break detection, app or schedule rules, activity stats, "lock instead of overlay" mode, warning notifications, sounds, themes, auto-update, payments, analytics, notarization.

## 7-day plan

| Day | Date | Goal | Done when |
|---|---|---|---|
| 1 | Thu Dec 10 | Install Xcode, create project, paste code, build | "Start Break Now" shows the overlay on every display |
| 2 | Fri Dec 11 | Fix any compile errors, grant Accessibility, test strict mode and screen lock | Keyboard and mouse lock in strict mode, and the break ends by itself at 0:00 |
| 3 | Sat Dec 12 | Run the full test list in XCODE-SETUP.md | Every item passes or is fixed |
| 4 | Sun Dec 13 | Final name, app icon, version 1.0, use it yourself all day | You trust it on your own Mac |
| 5 | Mon Dec 14 | Archive, zip, install on a second Mac or user account following the README | A clean install works using only the written steps |
| 6 | Tue Dec 15 | Publish the zip (GitHub Releases recommended) with install steps | **Shipped:** public download link exists |
| 7 | Wed Dec 16 | Buffer: fix bugs from the test install, re-publish | Done |

## Risks

| Risk | Mitigation |
|---|---|
| Code has not been compiled yet | Day 2 is reserved for fixing build errors. Paste exact errors into this thread. |
| Locking yourself out | Strict mode is off by default. Breaks always end by themselves, max 15 min, and a failsafe kills the app if a break overruns. First test with a 1 min break. |
| Accessibility permission stops working after a rebuild | Use your Personal Team signing, not "Sign to Run Locally", so the signature stays stable [unsure: may still reset occasionally]. Fix: remove StepAway from the Accessibility list with "-" and add it again. |
| Gatekeeper scares users ("Apple could not verify...") | Clear install steps. On macOS 15+ the old right-click > Open shortcut no longer works, so the steps use Open Anyway. Paying $99 for Developer ID + notarization later removes this. |
| Input lock cannot block everything: the pointer still moves, power button, some trackpad gestures, hot corners [unsure about gestures] | Acceptable for v1. The goal is strong friction, not a prison. |
| Screen lock uses a private Apple function (SACLockScreenImmediate) [unsure it survives future macOS] | Falls back to sleeping the display. Fine outside the App Store. |
| Settings window may open behind other apps (menu bar apps are never frontmost) [unsure] | Code activates the app after opening it. On the Day 3 test list. |
| Free Personal Team certificate expires [unsure: about 1 year] | Rebuild with a fresh certificate when it does. Not a ship blocker. |
| Feature creep | Anything not in the v1 list waits for v1.1. |

## Open questions for Ryan

1. Final app name? (Default: keep StepAway.)
2. Where to publish the zip? Recommendation: a free GitHub repo with a Release. Gumroad or a website can come later.
