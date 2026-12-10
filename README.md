<p align="center">
  <img src="StepAway-icon.png" width="128" alt="StepAway icon: a coffee cup with steam shaped like a pause symbol">
</p>

<h1 align="center">StepAway</h1>

<p align="center">
  A Mac menu bar app that makes you take breaks.<br>
  <a href="../../releases/latest"><b>Download the latest version</b></a> · macOS 14 or later
</p>

StepAway counts down in your menu bar while you work. When time is up, it covers every display with a break screen until the break is over.

## Features

- **Menu bar countdown.** See the time left until your next break, and pause, reset, or start a break from the menu.
- **Full-screen breaks on every display.** The break screen also covers full-screen apps.
- **Skipping takes effort.** The skip button unlocks after a delay, and you can require holding it for 3 seconds.
- **Strict mode.** No skipping. It can also block your keyboard and mouse.
- **Screen lock.** Optionally lock your Mac when a break starts.
- **Launch at login.**

## Install

1. Download `StepAway-1.0.zip` from the [latest release](../../releases/latest) and double-click it to unzip.
2. Open the **StepAway 1.0** folder and drag **StepAway** into your **Applications** folder.
3. Open StepAway. macOS will say Apple could not verify it. Click **Done**, not **Move to Trash**.
4. Go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway** next to StepAway. Enter your password.
5. Open StepAway again and confirm. A cup icon appears in your menu bar.

You only need to do this once. If **Open Anyway** isn't there, open StepAway again, click **Done**, and look again.

**Why the warning?** StepAway isn't notarized by Apple, which requires a paid developer account.

## Settings

Click the cup icon, then **Settings...**

| Setting | Default | Range |
|---|---|---|
| Work | 30 min | 5 to 120 min |
| Break | 5 min | 1 to 15 min |
| Skip delay | 15 s | 0 to 120 s |
| Hold to skip | Off | |
| Strict mode | Off | |
| Lock screen when a break starts | Off | |
| Launch at login | Off | |

## Strict mode

> **There is no emergency exit in strict mode.** The break ends when its timer runs out, and putting your Mac to sleep won't end it early. Save your work first, and try it with a 1-minute break.

Strict mode removes the skip button and hides the Dock and menu bar. To also block the keyboard, clicks, and scrolling, give StepAway permission:

1. In StepAway's Settings, turn on **Strict mode** and click **Grant Access...**
2. In **System Settings > Privacy & Security > Accessibility**, turn on StepAway.
3. Quit StepAway and open it again.

If StepAway freezes during a break, it shuts itself down about 10 seconds after the break should have ended.

## Privacy

StepAway collects no data and doesn't connect to the internet. It uses Accessibility access only to block input during strict breaks.

## Troubleshooting

**Strict mode stopped blocking input after an update.** In **System Settings > Privacy & Security > Accessibility**, select StepAway, click **-**, then grant access again.

**There's no window when I open it.** That's normal. Look for the cup icon in the menu bar.

## Uninstall

1. Turn off **Launch at login** in StepAway's Settings, then quit StepAway.
2. Move StepAway from **Applications** to the Trash.
3. Remove it from **System Settings > Privacy & Security > Accessibility**.
