# Testing Strategy Skill - Garmin Connect IQ

## Overview
Testing approach for BLE_RSSI_INDICATOR on epix gen 2 and simulator.

## Test Levels

### 1. Unit Testing (Monkey C)
Monkey C has limited unit testing framework. Use manual verification:

```monkeyc
// Test helper in source/TestHelpers.mc (excluded from release build)
class TestHelpers {
    static function assertEqual(expected, actual, msg) {
        if (expected != actual) {
            System.println("FAIL: " + msg + " - Expected: " + expected + " Actual: " + actual);
        } else {
            System.println("PASS: " + msg);
        }
    }
    
    static function assertTrue(condition, msg) {
        if (!condition) {
            System.println("FAIL: " + msg);
        } else {
            System.println("PASS: " + msg);
        }
    }
}
```

### 2. Simulator Testing
Fast iteration for UI, logic, flow.

#### Setup (VS Code — preferred)
1. Command Palette (`Ctrl+Shift+P`) → **Monkey C: Build** (builds `bin/BLE_RSSI_INDICATOR.prg` for `epix2_sim`, signed with `developer_key`)
2. Command Palette → **Monkey C: Run** (launches `simulator.exe` with the `.prg`)
3. Build output appears in the task terminal; compile errors in **Problems** (`Ctrl+Shift+M`); language-server log in **View → Output → Monkey C**

Direct CLI also works if `monkeyc` is on PATH and `-y <developer_key>` is supplied:
```bash
monkeyc -o bin/BLE_RSSI_INDICATOR.prg -f monkey.jungle -y <path-to-developer_key> -d epix2_sim -w
```
Developer key on this machine: `%APPDATA%\Garmin\developer_key` (no `.der` extension).

#### Simulator Troubleshooting
- **Watch flashes then disappears / doesn't show up**: check `%APPDATA%\Garmin\ConnectIQ\simulator.ini` — `WindowX/WindowY` may point off-screen (e.g. `2466` on a disconnected monitor). Reset to `100,100`. Also `Alt+Tab` — the window may open behind VS Code.
- **Stale build**: `bin/test_epix2_*.prg` from an earlier build can mask fixes. Always **Monkey C: Build** immediately before **Monkey C: Run**.
- **Multiple instances**: close any existing `simulator.exe` before relaunching.
- **Runtime crash on launch**: IQ error dialog appears inside the simulator window with file:line. Copy that text — Problems panel only shows compile-time issues.

#### What to Test in Simulator
- [ ] App launches without crash
- [ ] Main view displays correctly
- [ ] Menu opens and items work
- [ ] View navigation (push/pop)
- [ ] Layout renders on different screen shapes (round/square)
- [ ] Font scaling (if supported)
- [ ] Locale/language switching
- [ ] Timer/animation behavior
- [ ] Settings persistence
- [ ] Error handling (mock BLE failures)

#### Simulator Limitations
- **BLE**: Limited/mock support only
- **GPS**: Simulated locations
- **Sensors**: Simulated data
- **Haptics**: No vibration motor — `Attention.vibrate()` calls execute but are not felt. Verify haptics on device only; use UI flash/counter in sim to verify the code path.
- **Performance**: Runs on x86, much faster than device
- **Display**: Window, not round AMOLED
- **AOD**: Not simulated
- **Battery**: Not simulated

### 3. Device Testing (epix gen 2)
Essential for BLE, performance, real-world validation.

#### Setup
Use VS Code **Monkey C: Build** (device `epix2`), then deploy the signed
`bin/BLE_RSSI_INDICATOR.prg` via Garmin Express / USB sideload, or
**Monkey C: Run** with the physical device selected where supported.
CLI equivalent requires `-y <developer_key>` and `-f monkey.jungle`.

#### What to Test on Device
- [ ] **BLE Scan**: Finds real devices, RSSI values realistic
- [ ] **BLE Connect**: Connects to target device reliably
- [ ] **RSSI Updates**: Real-time, accurate dBm values
- [ ] **UI Performance**: 30-60fps, no jank
- [ ] **Battery Impact**: Measure drain over 1 hour
- [ ] **Sunlight Readability**: High contrast, visible outdoors
- [ ] **AOD Mode**: Simplified UI, updates work
- [ ] **Wrist Gestures**: Raise to wake, gesture backlight
- [ ] **App Lifecycle**: Suspend/resume, background/foreground
- [ ] **Bluetooth Toggle**: Handles BT off/on gracefully
- [ ] **Multiple Devices**: Handles multiple BLE devices
- [ ] **Reconnection**: Auto-reconnect after disconnect
- [ ] **Memory**: No leaks over extended use
- [ ] **Edge Cases**: Device OOR, low battery, notifications

### 4. Regression Testing
Run after each significant change:

```bash
# Quick regression (VS Code tasks preferred: Monkey C: Build)
monkeyc -o bin/BLE_RSSI_INDICATOR.prg -f monkey.jungle -y <developer_key> -d epix2_sim -w
monkeyc -o bin/BLE_RSSI_INDICATOR.prg -f monkey.jungle -y <developer_key> -d epix2 -w
echo "Build complete. Deploy bin/BLE_RSSI_INDICATOR.prg to device."
```

## Test Scenarios for BLE RSSI Indicator

### Scenario 1: First Launch
1. Install app
2. Launch from app menu
3. Verify main view shows "Click the menu button"
4. Press menu button → menu appears
5. Select items → console shows "item 1"/"item 2"

### Scenario 2: BLE Scanning (Device Only)
1. Enable Bluetooth on watch
2. Have BLE device advertising nearby (phone, HR strap, etc.)
3. Start scan from menu
4. Verify device appears in list
5. Verify RSSI values update (-30 to -100 dBm typical)
6. Stop scan

### Scenario 3: BLE Connection & Monitoring
1. Scan and find target device
2. Connect to device
3. Verify connection state changes
4. Verify RSSI reads periodically
5. Move device away → RSSI drops
6. Move device close → RSSI improves
7. Disconnect (or let timeout)
8. Verify cleanup

### Scenario 4: Background/Foreground
1. Start scan/monitoring
2. Press back button → app exits (onStop)
3. Relaunch app → state restored? (onStart)
4. Verify monitoring resumes or UI shows stopped state

### Scenario 5: Battery Test
1. Start continuous monitoring
2. Note battery % at start
3. Run for 1 hour
4. Note battery % at end
5. Calculate drain (target: <5%/hour)

### Scenario 6: Stress Test
1. Rapid connect/disconnect cycles (10x)
2. Rapid scan start/stop (20x)
3. Rotate watch (if orientation changes)
4. Receive phone notification during monitoring
5. Verify no crashes, memory stable

## Automated Testing (CI/CD)

### GitHub Actions Example
```yaml
# .github/workflows/test.yml
name: Build and Test
on: [push, pull_request]
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Setup Connect IQ SDK
        uses: garmin/connectiq-sdk-action@v1
      - name: Build for simulator
        run: monkeyc -o test.prg -m manifest.xml -z resources/*.xml -u source/*.mc
      - name: Build for epix2
        run: monkeyc -o test.prg -m manifest.xml -z resources/*.xml -u source/*.mc -d epix2
```

## Debugging Tips

### Console Output
```monkeyc
// Debug logging (remove in release)
System.println("DEBUG: RSSI = " + rssi);
System.println("DEBUG: State = " + state.toString());
```

### Simulator Debug
- Use `connectiq sim --verbose` for more output
- Check simulator console for `System.println` output
- Use "Monkey C: Debug" in VS Code for breakpoints (limited)

### Device Debug
- Connect via USB
- Use `connectiq log` to view device logs
- Limited debugging on device (no breakpoints)

### Common Issues
| Symptom | Likely Cause | Fix |
|---------|--------------|-----|
| App crashes on launch | Syntax error, missing import | Check compiler output |
| BLE scan returns nothing | Permission missing, BT off | Check manifest, enable BT |
| RSSI always 0 | Not connected, callback not set | Implement onRssiRead |
| UI freezes | Blocking in onUpdate | Move work to Timer |
| Memory grows | Bitmap leak, timer not stopped | Null refs in onHide |

## Test Checklist Before Release

### Functionality
- [ ] All menu items work
- [ ] BLE scan/connect/disconnect
- [ ] RSSI displays correctly
- [ ] Settings persist
- [ ] No crashes in normal use

### Performance
- [ ] 30fps minimum on device
- [ ] <100ms app launch time
- [ ] <5% battery/hour scanning
- [ ] Memory stable over 1 hour

### Compatibility
- [ ] Works on epix gen 2
- [ ] Works on other API 5.0+ devices (if targeted)
- [ ] Handles round/square screens
- [ ] Handles different locales

### Polish
- [ ] No typos in strings
- [ ] Icons sharp on AMOLED
- [ ] Smooth animations
- [ ] Helpful error messages
- [ ] App icon looks good in launcher

## Release Build
```bash
# Production build via VS Code Monkey C: Build (signed, epix2)
# CLI equivalent:
monkeyc -o bin/BLE_RSSI_INDICATOR.prg -f monkey.jungle -y <developer_key> -d epix2 -r -w
```

## Verified Baseline (2026-12-14)
Counter app confirmed working on device + simulator:
- START increments, DOWN decrements, UP-hold opens menu, BACK exits
- `VibeProfile(50, 200)` pulse on increment/decrement (device only)
- Delegate receives view via constructor; no `getCurrentView()` lookups

## BLE Scanner Verified (2026-12-14, device only — sim BLE is mock)
- START starts scan; device list shows name + RSSI; UP/DOWN page through devices
- Lock-on: START on a device → `LOCKED` header, live RSSI/name for that device only; START again unlocks
- Menu: Start Scan / Stop Scan / Lock Device / Unlock / Clear List
- Test on physical epix2 with Bluetooth on and a nearby advertiser (phone/HR strap)

## Offline SVG UI Preview (2026-12-15)
Review every screen without starting the simulator:
`tools/Generate-UIPreview.ps1` mirrors `onUpdate()` / `drawBars()` /
`drawDeviceList()` / `drawButtonIcons()` geometry (260x260 round epix2)
and writes `preview\*.svg` plus `preview\index.html`. States:
`empty-stopped` (play icon), `empty-scanning` (lock icon),
`browse-list` (3-row sliding list, middle selected), `browse-level0..5`,
`locked-level0..5` (orange key icon, no UP/DOWN arrows), `menu`. Re-run
the script after any UI change (geometry, colors, strings, bar
thresholds). Font sizes approximate the Monkey C `FONT_*` constants; the
layout monkey bitmap is noted, not embedded. Verified rendering
2026-12-15 (browse-list, locked-level5, empty-stopped, menu,
launcher_icon spot-checked in browser).

## Tasks & Simulator Simulation (2026-12-15)
Full procedure in `tasks-simulator.md`. Summary of verified facts:
- `.vscode/tasks.json` tasks: `Build Project` (default build, `Ctrl+Shift+B`),
  `Launch Simulator` (background), `Run App on Simulator (monkeydo)`,
  `Clean Build`, `Deploy to Device`. The composite `Build + Run on Simulator`
  task was removed 2026-12-15 — run the three steps in order instead.
- Canonical output is `bin\BLE_RSSI_INDICATOR.prg` for Build, Run, and Deploy.
  Historical mismatch (`test.prg` vs `BLE_RSSI_INDICATOR.prg`) caused the
  simulator to run a stale binary — check `bin\` timestamps when behaviour
  does not match edited source. `.md` files under `skills/` are not compiled
  and cannot cause Monkey C runtime errors.
- Simulator BLE simulation verified 2026-12-15 (mock-only): launch clean
  (`Stopped  0` / `No devices yet`, no IQ error dialog); START toggles
  `Scanning...`/`Stopped` via `setScanState` without throwing; UP-hold opens
  the menu; selecting a menu item and UP/DOWN browsing on the empty list all
  run without error. Real advertisements, RSSI values, and lock-on tracking
  remain physical-epix2-only verification.