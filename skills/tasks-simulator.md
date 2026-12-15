# Tasks & Simulator Skill - BLE_RSSI_INDICATOR

## Overview
How to build, run on the simulator, clean, and deploy this project using
`.vscode/tasks.json`. Read this before running any task. The composite
`Build + Run on Simulator` task was removed on 2026-12-15; run the three
steps below in order instead.

## Fixed Facts (this machine)
- SDK: `C:\Users\Rubenvt\AppData\Roaming\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-9.3.1-2026-12-07-7ab200325\bin\`
  (`monkeyc.bat`, `monkeydo.bat`, `simulator.exe` in that folder)
- Developer key: `C:\Users\Rubenvt\Garmin\developer_key` (no `.der` extension)
- Device: `epix2` (manifest product + `-d epix2` + `monkeydo ... epix2` must agree)
- Canonical output: `bin\BLE_RSSI_INDICATOR.prg` — Build, Run, and Deploy
  must all reference this one file. See "Filename Rule" below.

## Task Inventory (`.vscode/tasks.json`)
| Label | Type | Purpose |
|---|---|---|
| `Launch Simulator` | shell, background | Starts `simulator.exe`. No build, no app load. |
| `Run App on Simulator (monkeydo)` | shell | Loads the built `.prg` into the already-running simulator. |
| `Build Project` | shell, default build (`Ctrl+Shift+B`) | Compiles + signs to `bin\BLE_RSSI_INDICATOR.prg` (epix2). |
| `Build epix2pro47mm` / `Build fr265` / `Build d2mach1` | shell | Per-device builds → `bin\BLE_RSSI_INDICATOR_<device>.prg`. Added 2026-12-15. |
| `Clean Build` | shell | Deletes `bin\` recursively. |
| `Deploy to Device` | shell | Copies `bin\BLE_RSSI_INDICATOR.prg` to `This PC\EPIX\Internal Storage\GARMIN\Apps\`. |

Removed 2026-12-15: `Build + Run on Simulator` (composite `dependsOn`
sequence). Do not re-add it without a reason: it hid which step failed and
the background `Launch Simulator` step made ordering unreliable. Run the
steps manually in order (below).

## Filename Rule (root cause of stale-binary runtime errors)
Build, Run, and Deploy must use the **same** `.prg` path:
`bin\BLE_RSSI_INDICATOR.prg`.

Historical bug (fixed 2026-12-15): `Build Project` wrote `bin\test.prg`
while `Run App on Simulator (monkeydo)` executed `bin\BLE_RSSI_INDICATOR.prg`
and `Deploy to Device` copied `bin\test.prg`. The simulator then ran a
stale binary while the developer believed new code was loaded — presenting
as a "runtime error after an unrelated change". Markdown files under
`skills/` are never compiled (`monkey.jungle` references only
`manifest.xml`; only `source/*.mc` + `resources/` are compiled), so editing
a skill cannot cause a Monkey C runtime error. If behaviour does not match
the source you just edited, suspect a stale `.prg` first: check the file
timestamp in `bin\`, rebuild, then re-run.

## Correct Sequence: Build + Run on Simulator
Run in this exact order (Terminal > Run Task, or `Ctrl+Shift+B` for step 1):

1. **Build Project** — compiles `source/*.mc` + `resources/` for `epix2`,
   signed with the developer key, output `bin\BLE_RSSI_INDICATOR.prg`.
   Compile errors/warnings appear in the task terminal and the Problems
   panel (`Ctrl+Shift+M`, via the `$monkeyc` problem matcher).
2. **Launch Simulator** — starts `simulator.exe` in the background. Wait
   until the watch window is visible before step 3. If the window does not
   appear, see Troubleshooting (`simulator.ini`).
3. **Run App on Simulator (monkeydo)** — runs
   `monkeydo.bat bin\BLE_RSSI_INDICATOR.prg epix2`, which loads the app
   into the running simulator. The app starts in the simulator window;
   interact with the simulator's button controls.

Notes:
- Step 3 fails if step 2 has not finished starting, or if no simulator is
  running. Launch the simulator first; do not run `monkeydo` alone.
- Rebuilding (step 1) while the simulator is running is fine; you must
  still re-run step 3 to load the new `.prg`.
- Close any existing `simulator.exe` before relaunching to avoid multiple
  instances fighting over the same device.

## Task Details

### Build Project
```
monkeyc.bat -g -w --build-stats 1 -d epix2 -f monkey.jungle -o bin\BLE_RSSI_INDICATOR.prg -y C:\Users\Rubenvt\Garmin\developer_key
```
- `-g` debug symbols, `-w` warnings as errors surface in Problems,
  `--build-stats 1` build statistics, `-d epix2` target device,
  `-f monkey.jungle` project file (which sets `project.manifest`),
  `-o bin\BLE_RSSI_INDICATOR.prg` output, `-y <developer_key>` signing key
  (required; unsigned builds will not load/deploy correctly).
- This is the default build task: `Ctrl+Shift+B` runs it.

### Launch Simulator
```
simulator.exe   (isBackground: true, problemMatcher: [])
```
Starts the Connect IQ simulator only. It does not build or load the app.
The window position comes from
`%APPDATA%\Garmin\ConnectIQ\simulator.ini` (`WindowX`/`WindowY`); if the
watch flashes and disappears or never appears, reset those to `100,100`
(the window may be off-screen on a disconnected monitor) and check
`Alt+Tab` — it may open behind VS Code.

### Run App on Simulator (monkeydo)
```
monkeydo.bat bin\BLE_RSSI_INDICATOR.prg epix2
```
Loads the canonical `.prg` for device `epix2` into the running simulator.
The `.prg` path and device argument must match the Build step exactly.

### Clean Build
Deletes `bin\` recursively (`Remove-Item -Path bin -Recurse -Force`).
Use when builds behave strangely or stale artifacts
(`bin\test*.prg`, old `mir/`/`gen/` output) are suspected. The next
Build recreates `bin\`.

### Deploy to Device
Copies `bin\BLE_RSSI_INDICATOR.prg` to
`This PC\EPIX\Internal Storage\GARMIN\Apps\BLE_RSSI_INDICATOR.prg`.
Requires the epix2 connected over USB and visible as `EPIX`. Build first;
deploying copies whatever `.prg` is in `bin\` at that moment.

## Simulating BLE on the Simulator
Simulator BLE is **mock-only** (verified 2026-12-14, device-only for real
advertisements). You can exercise the code paths and catch runtime errors;
you cannot make real advertisements or realistic RSSI appear in the sim.

### What to exercise in the simulator
1. Launch: app opens on the main view (`Stopped  0`, `No devices yet`)
   with no IQ error dialog.
2. START (`onSelect` -> `toggleLock()` -> `toggleScan()` with an empty
   list): scan state toggles; header changes `Stopped`/`Scanning...`.
   `BluetoothLowEnergy.setScanState(...)` must not throw in the sim.
3. UP-hold (`onMenu`): menu opens (Start Scan / Stop Scan / Lock Device /
   Unlock / Clear List). Select each item; none may throw. Note the menu
   delegate receives the view via its constructor — see `ui-patterns.md`.
4. UP-tap / DOWN (`onPreviousPage`/`onNextPage`): with an empty or mock
   list, browsing must not throw (index guards in `nextResult()` /
   `previousResult()` / `onUpdate()`).
5. START again to stop scanning; confirm the header returns to `Stopped`.

### What the simulator cannot verify
- Real device discovery, names, service UUIDs, appearance values.
- Real RSSI values, filtering behaviour against live advertisements, or
  `isSameDevice()` matching between real advertisements.
- Lock-on tracking of a real moving device.
Verify all of the above on a physical epix2 with Bluetooth on and a nearby
advertiser (phone, HR strap). See `ble-development.md` and `testing.md`.

### Capturing a runtime error
- An IQ error dialog inside the simulator window shows the error type and
  `file:line` in `source/*.mc`. Copy that text verbatim — the Problems
  panel only shows compile-time issues, never runtime errors.
- `System.println` output appears in the simulator console / `monkeydo`
  terminal output.
- Reproduction checklist: note the exact button sequence (e.g. "launch ->
  START -> UP-hold -> Start Scan"), whether the `.prg` was freshly built
  (timestamp in `bin\`), and the dialog text. A runtime error that appears
  "after adding skills" is a stale-binary or unrelated-change artefact
  until proven otherwise: `.md` files are not compiled. Clean (`Clean
  Build`), rebuild, relaunch, and re-run `monkeydo` before concluding the
  error is in current source.

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| Watch flashes then disappears / never shows | `simulator.ini` `WindowX/WindowY` off-screen; window behind VS Code | Reset to `100,100` in `%APPDATA%\Garmin\ConnectIQ\simulator.ini`; `Alt+Tab` |
| `monkeydo` fails / app does not load | Simulator not running yet, or wrong `.prg` path/device | Run Launch Simulator first and wait; confirm `bin\BLE_RSSI_INDICATOR.prg` + `epix2` |
| App behaviour does not match edited source | Stale `.prg` (historical `test.prg` vs `BLE_RSSI_INDICATOR.prg` mismatch) | Rebuild (`Build Project`), check `bin\` timestamp, re-run `monkeydo`; `Clean Build` if in doubt |
| Runtime error after editing `skills/*.md` | False correlation — `.md` is not compiled | Clean + rebuild + relaunch; capture the IQ dialog `file:line` |
| Scan shows no devices in simulator | Expected: sim BLE is mock-only | Verify scanning on physical epix2 |
| Multiple simulator windows | Previous `simulator.exe` still running | Close existing instances before relaunching |
| Build succeeds, deploy copies old app | Deploy ran before/without a fresh build | Build Project immediately before Deploy to Device |

## Verification Checklist
- [ ] `Build Project` completes with no errors in Problems
- [ ] `bin\BLE_RSSI_INDICATOR.prg` timestamp is current
- [ ] Simulator window visible (check `simulator.ini` if not)
- [ ] `Run App on Simulator (monkeydo)` loads without an IQ error dialog
- [ ] START toggles scan state; UP-hold menu opens; each menu item runs
- [ ] UP/DOWN browsing with empty list does not throw
- [ ] Real BLE scanning/RSSI/lock-on verified on physical epix2 (not sim)
