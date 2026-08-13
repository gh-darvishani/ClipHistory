# ClipHistory

A tiny clipboard history manager for macOS. It remembers the last **100 things you copied**, and brings them back with <kbd>⌘</kbd><kbd>⇧</kbd><kbd>V</kbd>.

No dock icon, no window in your way — just a menu bar icon and a search panel that appears when you need it. Written in plain Swift + AppKit, a single source file, no dependencies, no analytics, no network access at all.

![The ClipHistory picker: a search field above a list of recently copied texts, each row numbered with its ⌘-shortcut and showing its length and time](docs/screenshot.png)

---

## Features

- **Keeps the last 100 copied texts**, oldest ones fall off automatically.
- **Global hotkey** <kbd>⌘</kbd><kbd>⇧</kbd><kbd>V</kbd> opens a floating picker from any app.
- **Type to search** — filters the history as you type.
- **Keyboard driven** — <kbd>↑</kbd><kbd>↓</kbd> to move, <kbd>Enter</kbd> to pick, <kbd>Esc</kbd> to dismiss, <kbd>⌘1</kbd>–<kbd>⌘9</kbd> to jump straight to one of the first nine entries.
- **Pastes for you** — picking an entry returns focus to the app you were in and sends <kbd>⌘</kbd><kbd>V</kbd>, so the text lands where your cursor was.
- **Skips passwords** — anything a password manager marks as concealed or transient (1Password and any app using the `org.nspasteboard` conventions) is never recorded.
- **Survives reboots** — history is stored on disk and reloaded on launch.
- **Stays out of your way** — runs as a menu bar accessory (`LSUIElement`), never appears in the Dock or the app switcher.

---

## Install

### Option 1 — download the app

1. Grab `ClipHistory.zip` from the [latest release](https://github.com/gh-darvishani/ClipHistory/releases/latest).
2. Unzip it and drag `ClipHistory.app` into `/Applications`.
3. The app is **ad-hoc signed, not notarized**, so Gatekeeper will block the first launch. Either right-click the app and choose **Open**, or clear the quarantine flag:

   ```bash
   xattr -dr com.apple.quarantine /Applications/ClipHistory.app
   ```

4. Launch it. A clipboard icon appears in the menu bar.
5. Grant **Accessibility** access when prompted (see below).

### Option 2 — build from source

Requires Xcode command line tools. No package manager, no project file.

```bash
git clone https://github.com/gh-darvishani/ClipHistory.git
cd ClipHistory
./build.sh
```

`build.sh` compiles the binary, assembles the `.app` bundle, ad-hoc signs it, installs it to `/Applications`, and reloads the launch agent if one is installed.

---

## Accessibility permission

Automatic pasting works by synthesizing a <kbd>⌘</kbd><kbd>V</kbd> keystroke, which macOS only allows for trusted apps. On first launch ClipHistory asks for it. If you skip that, enable it later at:

**System Settings → Privacy & Security → Accessibility → +** and add `/Applications/ClipHistory.app`, then restart the app.

Without this permission everything still works — picking an entry puts it on the clipboard, you just press <kbd>⌘</kbd><kbd>V</kbd> yourself.

> If you move or rebuild the app, macOS may treat it as a new binary. Remove the stale entry from the Accessibility list with `−` and add it again.

---

## Start it automatically at login

### Option A — Login Items

**System Settings → General → Login Items → +**, then add `/Applications/ClipHistory.app`.

### Option B — launch agent

Slightly sturdier: starts at login *and* restarts the app if it ever crashes, while still respecting a manual quit.

Save this as `~/Library/LaunchAgents/dev.webhead.cliphistory.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>dev.webhead.cliphistory</string>
    <key>ProgramArguments</key>
    <array>
        <string>/Applications/ClipHistory.app/Contents/MacOS/ClipHistory</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <dict>
        <key>SuccessfulExit</key>
        <false/>
    </dict>
    <key>ProcessType</key>
    <string>Interactive</string>
</dict>
</plist>
```

Then load it:

```bash
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/dev.webhead.cliphistory.plist
```

`KeepAlive → SuccessfulExit: false` is the important part: a crash brings the app back, but quitting from the menu bar leaves it closed instead of relaunching it in a loop.

Useful afterwards:

```bash
launchctl kickstart -k gui/$(id -u)/dev.webhead.cliphistory   # restart (after a rebuild)
launchctl bootout gui/$(id -u)/dev.webhead.cliphistory        # stop until next login
```

---

## Where your data lives

```
~/Library/Application Support/ClipHistory/history.json
```

A plain JSON array of `{ text, date }`, newest first, capped at 100 entries. It is **not encrypted** — treat it like any other unencrypted file in your home directory. Nothing is ever sent anywhere; the app makes no network requests.

Clear it any time from the menu bar → **پاک کردن تاریخچه** (Clear history), or just delete the file.

---

## How it works

| Piece | Approach |
|---|---|
| Detecting copies | Polls `NSPasteboard.general.changeCount` every 0.4s — the standard approach, as macOS has no clipboard-change notification |
| Global hotkey | Carbon `RegisterEventHotKey`, which needs no special permission |
| Picker window | A `.nonactivatingPanel` `NSPanel` at `.floating` level, with an `NSTableView` and a search field |
| Restoring focus | Records `NSWorkspace.shared.frontmostApplication` before showing, reactivates it after a pick |
| Pasting | `CGEvent` synthesizing <kbd>⌘</kbd><kbd>V</kbd>, posted to `.cgAnnotatedSessionEventTap` |
| Persistence | `Codable` → JSON in Application Support, written atomically |

The whole thing is about 525 lines in [`Sources/main.swift`](Sources/main.swift).

---

## Known limitations

- **Text only.** Images, files, and rich text are not captured — copying an image simply leaves the history untouched.
- **Formatting is dropped.** Entries are stored and pasted as plain text.
- **Not notarized.** Ad-hoc signed only, so the first launch needs the Gatekeeper workaround above.
- **Fixed hotkey.** <kbd>⌘</kbd><kbd>⇧</kbd><kbd>V</kbd> is hardcoded; changing it means editing `main.swift` and rebuilding.
- **Menu bar labels are in Persian.** The UI strings are not localized yet.
- **Polling costs a wakeup every 0.4s.** Negligible in practice, but it is not a zero-cost background app.

---

## License

MIT — see [LICENSE](LICENSE).
