# StepAway: Xcode setup, testing, packaging, install steps

Assumes macOS 14 or newer and **Xcode 26 or newer** from the Mac App Store (the code uses Swift 6.2 features). Menu names can differ slightly between Xcode versions [unsure for the newest release]. No paid developer account needed.

## Part A: Create the project (Day 1)

1. Open Xcode. If asked to install platforms, macOS is enough.
2. **Xcode > Settings > Accounts > +** > Apple Account. Sign in with your normal Apple ID. This creates a free "Personal Team".
3. **File > New > Project** > **macOS** > **App** > Next.
   - Product Name: `StepAway`
   - Team: *Your Name (Personal Team)*
   - Organization Identifier: e.g. `com.yourname` (anything unique, never change it later)
   - Interface: **SwiftUI**, Language: **Swift**, Testing System: None, Storage: **None**
4. Save to e.g. `~/Developer/StepAway`.

## Part B: Add the code

1. In the left sidebar, **delete `ContentView.swift`** (Move to Trash).
2. Open `StepAwayApp.swift` and replace all its contents with the provided `StepAwayApp.swift`.
3. Drag these files from Finder into the yellow `StepAway` folder in the sidebar: `Settings.swift`, `BreakTimer.swift`, `EnforcementService.swift`, `InputLock.swift`, `BreakOverlayView.swift`, `MenuBarMenu.swift`, `SettingsView.swift`.
   - In the dialog: **Copy items if needed** ticked, **StepAway** target ticked.

## Part C: Target settings (important)

Click the blue **StepAway** project at the top of the sidebar, then the **StepAway** target.

1. **General**: Minimum Deployments = macOS **14.0**. App Category = Productivity.
2. **Info**: hover any row, click **+**, choose **Application is agent (UIElement)**, set **YES**. This hides the Dock icon.
3. **Signing & Capabilities**:
   - **Automatically manage signing** ON, Team = your Personal Team. Do not pick "Sign to Run Locally": it changes the signature on every build, which makes macOS forget the Accessibility permission.
   - **Remove App Sandbox**: hover the "App Sandbox" section and click the trash icon (or the x). The keyboard lock cannot work inside the sandbox.
   - Keep **Hardened Runtime** as is.

## Part D: First run

1. Press **Cmd-R**. No window appears. That is correct. Look for the cup icon and countdown in the menu bar.
2. Click it, choose **Settings...**, set **Break: 1 min**. Then click the menu bar item > **Start Break Now**. The overlay should cover every display and end after 1 minute.
3. If the build fails, copy the full error text from the Issue navigator (Cmd-5) and paste it in the thread.

## Part E: Strict mode and keyboard lock (Day 2)

1. Keep Break at **1 min** for all lock testing.
2. In Settings turn on **Strict mode**. Click **Grant Access...**, then switch StepAway ON in System Settings > Privacy & Security > Accessibility.
3. Quit StepAway (menu) and run again with Cmd-R. [unsure: a restart may not be needed, but it is the safe path]
4. **Start Break Now**. Typing, clicking and scrolling should do nothing (the pointer still moves). Press **Control-Option-Command-E**: nothing should happen. The break must end by itself after 1 minute.
5. Start another break and press **Cmd-Option-Esc**: nothing should happen.
6. Turn strict mode off, turn on **Lock screen when a break starts**, start a break. The Mac should lock. Unlock with your password: the overlay is still there with the countdown.
7. If the input lock stops working after a rebuild: in the Accessibility list select StepAway, click **-**, then run the app and grant again.

**If something goes wrong:** there is no emergency exit. Wait: the break ends at 0:00, and a failsafe kills StepAway 10 seconds later if it froze. Worst case, hold the power button. Save your work before testing.

## Part F: Test list (Day 3)

- [x] Menu bar countdown updates every second; Pause shows "Paused"; Reset Timer restarts the full work length
- [x] Settings... opens the Settings window in front of other apps
- [x] Skip unlocks after the delay and ends the break
- [x] Hold to skip: releasing early cancels, holding 3 s skips
- [x] Break ends on its own at 0:00
- [x] Overlay covers a full-screen app (e.g. Safari full screen) and every Space
- [ ] Second display covered; unplug/plug a display mid-break (needs an external display)
- [x] Strict: no skip, Dock and menu bar hidden, Cmd-Tab blocked
- [x] Strict + Accessibility: keyboard, clicks and scrolling blocked, Ctrl-Opt-Cmd-E and Cmd-Option-Esc do nothing, the break ends by itself
- [x] Strict + lock screen together: password can be typed on the lock screen; after unlock the input lock is back
- [x] Strict without Accessibility: overlay still works, no lock, no crash
- [x] After any break ends, keyboard and mouse work normally everywhere
- [x] Pause/Resume keeps the remaining time
- [x] Sleep and wake between breaks: timer restarts at full work length (simulated only)
- [x] Sleep and wake during a break: the break continues with the right time left, and the password can be typed on the lock screen
- [ ] Launch at login: turn on, log out and in, app starts (test with the copy in /Applications)
- [x] Quit works

## Part G: Package a release (Day 5)

1. **Version**: target > General > Version `1.0`, Build `1`.
2. Toolbar destination: **Any Mac**. Then **Product > Archive**.
3. In the Organizer window, right-click the new archive > **Show in Finder**. Right-click the `.xcarchive` > **Show Package Contents** > `Products/Applications/StepAway.app`. Copy `StepAway.app` to your Desktop. [unsure: "Distribute App > Copy App" may also work with a free account; this path always works]
4. Zip it in Terminal (keeps the code signature intact, unlike some zip tools):
   ```
   cd ~/Desktop
   ditto -c -k --keepParent StepAway.app StepAway-1.0.zip
   ```
5. Test on a second Mac or a second user account using only the install steps below.

## Part H: Install steps for users (put these on the download page)

1. Download `StepAway-1.0.zip` and double-click it to unzip.
2. Drag **StepAway** into your **Applications** folder.
3. Open StepAway. macOS will say Apple could not verify it. Click **Done** (not Move to Trash).
4. Open **System Settings > Privacy & Security**, scroll down, click **Open Anyway** next to StepAway, and enter your password.
5. Open StepAway again and click **Open**. The cup icon appears in the menu bar.
6. Optional, for strict mode input blocking: click the menu bar icon > **Settings...**, turn on Strict mode, click **Grant Access...**, and switch StepAway on.

Why the warning: StepAway is not notarized by Apple. It collects no data and needs no network access.

## Part I: Publish (Day 6)

Recommended: create a free public GitHub repository, add the install steps above as `README.md`, then **Releases > Draft a new release**, tag `v1.0`, attach `StepAway-1.0.zip`, Publish. The release link is your download link.
