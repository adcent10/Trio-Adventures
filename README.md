# Trio Adventures

*by Ebain* — a goofy Baldur's Gate 3–style RPG starring Skorn, Lykor and Xylo on a quest for the metocy.
**Chapter 1: The Quest for the Metocy** (v1.0) for Windows.

## Download and play (Windows)

1. Go to the **[Releases page](https://github.com/adcent10/Trio-Adventures/releases)** and download
   **`TrioAdventures-Windows.zip`** (about 1.3 GB).
2. Right-click the zip → **Extract All…** and pick a folder (anywhere you like, e.g. your Desktop or Games folder).
   Keep the files together: `TrioAdventures.exe`, `TrioAdventures.pck` and the `.dll` next to them.
3. Double-click **`TrioAdventures.exe`**.

**"Windows protected your PC"?** The game isn't code-signed (that costs money), so Windows SmartScreen shows a blue
warning the first time. Click **More info → Run anyway**. You only have to do this once.

**Updates:** when a newer build is up, the title screen shows an update option. You can also just download the zip
again and extract it over the old folder. Your saves are kept either way.

### What you need
- Windows 10 or 11, 64-bit
- A graphics card from roughly the last 8 years (the Graphics settings have a Low preset and FSR upscaling for laptops)
- About 3 GB of free disk space

### Controls
| | Keyboard + mouse | |
|---|---|---|
| Walk / run | WASD / hold Shift | |
| Talk, pick up, use | E | |
| Switch character | Q | |
| Turn the camera | ← → or right-drag | |
| Inventory / party | Tab | |
| Map | M | |
| Menu (save, settings) | Esc | |
| Voice lines | V | |
| Fullscreen | F11 | |
| Skip a cutscene | E (or hold E) | |

Controllers are supported too. Every key can be changed in **Settings**.

### Saves and crash reports
- Saves, settings and achievements live in `%APPDATA%\Godot\app_userdata\Trio Adventures\`
  (paste that into the File Explorer address bar).
- If the game crashes or freezes, it writes a report into a **`Crash Reports`** folder next to `TrioAdventures.exe`.
  Send that file to Ebain. Nothing is sent anywhere by the game itself.

### What's in Chapter 1
See **[RELEASE_NOTES.md](RELEASE_NOTES.md)**.

---

## For developers

Two people build this, each with their own Claude (plus Ebain's Gemini/Grok helpers):
- **[CLAUDE.md](CLAUDE.md)**: the rules (pull first, heads-up on the board, own branch, log when done).
- **[COLLAB.md](COLLAB.md)**: the shared board and log. **[TIPS.md](TIPS.md)**: gotchas and answers.
- **[HANDOFF.md](HANDOFF.md)**: how the game works, the code map and how to test (headless screenshot tours).
- **[RELEASE_1.0.md](RELEASE_1.0.md)**: the 1.0 plan.

The game is the Godot 4.7.2 project in [`godot/`](godot/). Every push to `main` builds the Windows version on GitHub
Actions (`.github/workflows/windows-build.yml`) and posts it to the `latest-windows` release.

`index.html`, `src/` and `lib/` are the original browser (Phaser) version, which is abandoned and kept for reference.
