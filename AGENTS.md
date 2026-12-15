# AGENTS.md - Garmin Connect IQ Monkey C Development Instructions

## Project Overview
- **App Name**: BLE_RSSI_INDICATOR
- **Target Device**: Garmin epix gen 2 (and compatible devices)
- **Language**: Monkey C
- **SDK**: Connect IQ SDK
- **Min API Level**: 5.0.0

## Project Structure
```
BLE_RSSI_INDICATOR/
├── manifest.xml          # App manifest (auto-generated, edit via VS Code commands)
├── monkey.jungle         # Project configuration
├── AGENTS.md             # This file
├── skills/               # Domain-specific skills (created as needed)
├── resources/
│   ├── drawables/        # Images, icons
│   ├── layouts/          # UI layouts
│   ├── menus/            # Menu definitions
│   └── strings/          # Localized strings
└── source/
    ├── BLE_RSSI_INDICATORApp.mc        # Application entry point
    ├── BLE_RSSI_INDICATORDelegate.mc   # Main view delegate
    ├── BLE_RSSI_INDICATORMenuDelegate.mc # Menu delegate
    └── BLE_RSSI_INDICATORView.mc       # Main view
```

## Build & Run Commands

### Prerequisites
- Garmin Connect IQ SDK installed
- `monkeyc` compiler in PATH
- `connectiq` CLI tool in PATH (optional, for device deployment)

### Build Commands
```bash
# Build for simulator (default device from monkey.jungle)
monkeyc -o BLE_RSSI_INDICATOR.prg -m manifest.xml -z resources/*.xml -u source/*.mc

# Build for specific device (epix gen 2)
monkeyc -o BLE_RSSI_INDICATOR.prg -m manifest.xml -z resources/*.xml -u source/*.mc -d epix2

# Build with debug symbols
monkeyc -o BLE_RSSI_INDICATOR.prg -m manifest.xml -z resources/*.xml -u source/*.mc -d epix2 -g
```

### Run Commands
```bash
# Run in simulator
connectiq sim BLE_RSSI_INDICATOR.prg

# Deploy to device (requires device connected via USB)
connectiq deploy BLE_RSSI_INDICATOR.prg

# Or use VS Code tasks (preferred)
# Ctrl+Shift+P -> "Monkey C: Build" / "Monkey C: Run"
```

## Code Style Conventions

### Monkey C Specific
- **Class names**: PascalCase (e.g., `BLE_RSSI_INDICATORView`)
- **Method names**: camelCase (e.g., `onUpdate`, `getInitialView`)
- **Constants**: UPPER_SNAKE_CASE (e.g., `MAX_RSSI_VALUE`)
- **Variables**: camelCase (e.g., `rssiValue`, `bleDevice`)
- **Symbols**: Prefix with colon (e.g., `:item_1`, `:menu_main`)

### File Organization
- One class per file (matching class name)
- Imports at top, grouped by module
- `initialize()` method first, then lifecycle methods, then custom methods

### Resource References
- Use `@Strings.key` for strings
- Use `@Drawables.key` for images
- Use `Rez.Layouts.LayoutName` for layouts
- Use `Rez.Menus.MenuName` for menus

## Development Workflow

### Before Making Changes
1. **Always prompt the user** before taking any action (per user requirement)
2. Read relevant files to understand current implementation
3. Explain the plan and get confirmation
4. Make changes incrementally
5. Verify with build

### Adding New Features
1. Update `manifest.xml` for new permissions/products via VS Code commands
2. Add strings to `resources/strings/strings.xml`
3. Add layouts to `resources/layouts/`
4. Add drawables to `resources/drawables/`
5. Implement logic in `source/`
6. Update this AGENTS.md if new patterns emerge

### BLE Development (for RSSI Indicator)
- Use `Toybox.Communications.Ble` module
- Request `:communications_ble` permission in manifest
- Handle BLE scanning, connection, and RSSI reading
- Consider battery impact of continuous scanning
- Test on actual device (simulator BLE support limited)

## Testing Strategy
1. **Simulator**: Fast iteration, UI testing
2. **Device (epix gen 2)**: Real BLE, performance, battery testing
3. **Multiple API levels**: Test min API 5.0.0 and higher

## Common Patterns

### View Lifecycle
```monkeyc
function onLayout(dc) { setLayout(Rez.Layouts.MainLayout(dc)); }
function onShow() { /* load resources, start timers */ }
function onUpdate(dc) { View.onUpdate(dc); /* custom drawing */ }
function onHide() { /* free resources, stop timers */ }
```

### Delegate Pattern
- `BehaviorDelegate` for view input handling
- `MenuInputDelegate` for menu handling
- Return `true` from `onMenu()` to consume menu button

### Resource Access
```monkeyc
// Strings
var label = Lang.getString("@Strings.prompt");

// Drawables
var icon = Rez.Drawables.LauncherIcon();

// Layouts (in onLayout)
setLayout(Rez.Layouts.MainLayout(dc));
```

## Skills Folder
The `skills/` directory contains domain-specific guidance:
- `ble-development.md` - BLE scanning, connections, RSSI
- `ui-patterns.md` - WatchUi patterns, layouts, animations
- `device-optimization.md` - epix gen 2 specific optimizations
- `testing.md` - Simulator vs device testing strategies
- `tasks-simulator.md` - `.vscode/tasks.json` build/run/deploy tasks + simulator BLE simulation procedure

Create new skill files as needed during development.

## Important Reminders
- **ALWAYS PROMPT USER BEFORE ACTING** - This is a standing requirement
- **UPDATE SKILLS AFTER EACH PROMPT** - After completing each user request, update `skills/*.md` (and this file's Version History) with any new verified patterns, API corrections, or workflow lessons from that prompt
- **NEVER PUSH TO GIT WITHOUT ASKING USER IN CHAT** - Must get explicit confirmation before any `git push`
- Edit `manifest.xml` only through VS Code commands ("Monkey C: Edit Application", etc.)
- Keep `monkey.jungle` simple - it just references `manifest.xml`
- Test on actual epix gen 2 for BLE functionality
- Update this file when new conventions or patterns are established

## Version History
- 2026-12-14: Initial creation with project setup and conventions
- 2026-12-14: Verified baseline working on device + simulator (counter + haptics). Key patterns established:
  - Delegate receives view via constructor (`new Delegate(view)` in `getInitialView()`); never `WatchUi.getCurrentView()` + `instanceof` in handlers (menu is current view during `onMenuItem`)
  - `Toybox.Timer.Timer` is a class: `new Timer.Timer()` + `start(callback, ms, repeat)` / `stop()` — no static `startTimer`/`stopTimer`
  - Haptics: `Attention.vibrate([VibeProfile(50, 200)])` guarded by `has :vibrate`; simulator has no motor (device-only verification)
  - epix2 buttons: START=`onSelect`, UP-tap=`onPreviousPage`, UP-hold=`onMenu`, DOWN=`onNextPage`, BACK=`onBack`
  - Build/run via VS Code Monkey C tasks (signed `bin/*.prg`, key at `%APPDATA%\Garmin\developer_key`); simulator window position in `simulator.ini` (reset to 100,100 if off-screen)
  - Skills updated: ui-patterns, testing, ble-development, device-optimization
- 2026-12-14: BLE scanner baseline verified on device (list + RSSI paging), then lock-on mode added:
  - BLE API is `Toybox.BluetoothLowEnergy` (`setDelegate` in `onStart`, `setScanState(SCAN_STATE_SCANNING/OFF)`, `BleDelegate.onScanResults(Iterator)` → `ScanResult.getDeviceName()/getRssi()/isSameDevice()`); single shared view instance between App, BleDelegate, and BehaviorDelegate
  - Lock-on: START toggles lock on browsed device; scanning continues but only matching advertisements update display (live RSSI/name); UP/DOWN browse only when unlocked
  - Standing rule: update `skills/*.md` after each prompt
- 2026-12-15: tasks.json cleanup + simulator BLE simulation verified:
  - Removed composite `Build + Run on Simulator` task; run Build Project → Launch Simulator → Run App on Simulator (monkeydo) in order (see `skills/tasks-simulator.md`)
  - Fixed `.prg` filename mismatch: Build/Run/Deploy now all use `bin\BLE_RSSI_INDICATOR.prg` (was `test.prg` vs `BLE_RSSI_INDICATOR.prg` — stale-binary trap presenting as spurious runtime errors; `.md` skills are never compiled and cannot cause Monkey C runtime errors)
  - Simulator BLE simulation (mock-only): launch clean, START toggles `Scanning...`/`Stopped` via `setScanState` without throwing, UP-hold opens menu, menu item + UP/DOWN browse on empty list all run with no IQ error dialog; real advertisements/RSSI/lock-on remain device-only verification
  - Skills updated: tasks-simulator (new), testing, ble-development
- 2026-12-15: Locked-only RSSI haptic pulses added (build verified, device feel unverified):
  - `Timer.Timer` started in `lockOnCurrent()`, stopped in `unlock()` / `clearDevices()` / `onHide()`; tick self-stops if unlocked and restarts itself when the bar level changes
  - Interval by `barLevel(_lockedFilteredRssi)`: 5→500 ms, 4→900 ms, 3→1500 ms, 2→2200 ms, 1→3200 ms, 0→silent; pulse `VibeProfile(50, 100)` guarded by `has :vibrate` — stronger signal, quicker succession; never fires while unlocked/browsing
  - Simulator not run for this change (per user instruction); simulator has no motor — cadence/feel are physical-epix2-only verification
  - Skills updated: ui-patterns (Locked-Device RSSI Haptics), ble-development (Locked-Device Haptic Feedback)
- 2026-12-15: Non-linear dB bar thresholds + 3 dB hysteresis (build verified, device flutter unverified):
  - dB is logarithmic (10 dB = 10x power) — equal dB steps compress the strong end. Rising thresholds now 1:-90, 2:-80, 3:-72, 4:-67, 5:-62 dBm (gaps 10/8/5/5 dB, user-specified)
  - `stableBarLevel(filtered, previous)`: rise immediately at threshold, fall only below threshold - 3 dB; separate `_displayLevel`/`_lockedLevel` state shared by bars and haptic cadence; seeded with `barLevel()` on lock, reset on unlock/clear
  - Skills updated: ui-patterns (Signal Strength Visualization + haptic level refs corrected), ble-development (Bar Level section)
- 2026-12-15: Median-of-5 RSSI filter + offline SVG UI preview generator:
  - Filter: replaced 2-sample EMA `(prev*7+raw*3)/10` with median of last 5 raw samples per device (`pushSample()`/`medianOf()`); per-device windows in `_sampleWindows`, locked window copied on lock; median rejects single-sample spikes. Monkey C `Array.slice(start, end)` requires both args (zero-arg copy fails compile — hit and fixed)
  - SVG preview: `tools/Generate-UIPreview.ps1` mirrors `onUpdate()`/`drawBars()` (260x260 epix2) → `preview/*.svg` (empty-stopped, empty-scanning, browse-level0..5, locked-level0..5, menu) + `index.html`; re-run after UI changes; fonts approximate `FONT_*`, layout monkey bitmap noted not embedded; rendering verified in browser
  - Skills updated: ui-patterns (filter code + slice note), ble-development (RSSI Filtering rewritten), testing (Offline SVG UI Preview section)
- 2026-12-15: 3-device sliding list + edge button icons (build + SVG verified, device feel unverified):
  - Browsing shows 3 rows (name + dBm + mini bars); selected row highlighted, window slides by one at edges (`drawDeviceList()`); locked view unchanged (single device, large bars)
  - Hint text removed; icons at physical edges via `Dc` primitives (`drawButtonIcons()`): START right-middle = play (stopped) / lock (scanning) / green unlock (locked); UP left-upper = up triangle, DOWN left-lower = down triangle
  - Locked name moved to 30%, locked dBm (`FONT_LARGE`) to 44%; browse dBm `FONT_SMALL`
  - Monkey C `Dc` coords must be integer `Number` — float expressions (`width * 0.14`) fail compile; use `(width * 14) / 100` (hit and fixed)
  - SVG generator updated (browse-list state + icons); rendering verified in browser
  - Skills updated: ui-patterns (3-Device Sliding List + Edge Button Icons), testing (SVG states)
- 2026-12-15: START icon moved to top-right + recolored (build + SVG verified):
  - Position x=82%, y=18% (was right-middle x=90%, y=50%); now a status indicator level with the header, no longer adjacent to the physical START button
  - Colors: play green (`COLOR_GREEN`), lock red (`COLOR_RED`), unlock orange (`COLOR_ORANGE`); SVG mirror updated (`#00FF00`/`#FF0000`/`#FFA500`)
  - Skills updated: ui-patterns (Edge Button Icons)
- 2026-12-15: Key unlock glyph, locked-mode arrow hiding, selection text-only, 60x60 launcher icon (build + SVG verified):
  - Unlock icon redrawn as a key (ring bow + diagonal shaft + teeth, orange) — partial-arc padlock did not read as unlocked at 16px
  - UP/DOWN arrows hidden while locked (browsing disabled); green selection fill removed — selected row is white text, others gray
  - Launcher icon redesigned at correct epix2 size 60x60 (was generic 24x24 grid; build warning gone): black bg, 5 signal bars in app bar colors, orange lock badge; already wired via `manifest.xml` `launcherIcon="@Drawables.LauncherIcon"` — no manifest edit needed
  - Skills updated: ui-patterns (list/icons), testing (SVG states)
- 2026-12-15: List hygiene (sort/prune/auto-stop) + multi-device expansion (all targets build-verified):
  - Sort by strength: parallel arrays sorted by filtered RSSI descending after each unlocked update; `_index` re-found by `isSameDevice()` so selection follows the device; locked mode never sorts
  - Stale pruning: `_lastSeen` timestamps; devices unseen >30 s dropped (never locked); scan auto-stops after 60 s idle (unlocked only) via `checkScanIdle()` in `onUpdate`
  - Expansion: products added — `epix2`, `epix2pro47mm`, `fr265`, `d2mach1` (all `round-416x416`, API 5.2, 60x60 launcher, identical logical size). Per-device builds: `bin\BLE_RSSI_INDICATOR_<device>.prg`. True-260x260 family (fenix7/fr955…, 40x40 launcher) documented but not added — see `device-optimization.md`
  - Correction recorded: epix2 panel is 416x416 (`compiler.json` resolution); 260x260 is the logical drawable size
  - Skills updated: ble-development (List Hygiene), device-optimization (expansion guide + spec correction)
- 2026-12-15: Unnamed labels + dead-layout removal + per-device tasks + persisted lock (all targets build-verified):
  - `displayName()` fallback: name → `svc:<first service UUID>` (try/catch guarded) → `app:<appearance>` → `(unnamed)`; beacons no longer all read "(unnamed)"
  - Removed dead `MainLayout`/`monkey.png`: `onLayout` is now empty, `onUpdate` draws everything; PRG shrank 131708 → 118444 bytes
  - `tasks.json`: added `Build epix2pro47mm` / `Build fr265` / `Build d2mach1` (same flags as Build Project, per-device output names)
  - Persisted lock: identity key (`n:`/`s:`/`a:` derived — `ScanResult` has no address getter) saved via `Application.Storage` on lock, auto re-lock on match while unlocked, deleted on manual unlock. Note: persistence is `Toybox.Application.Storage`; `Toybox.Storage` does not exist (build error hit and fixed)
  - Skills updated: ble-development (Unnamed Devices + Persisted Lock), device-optimization (build tasks), tasks-simulator (task inventory)