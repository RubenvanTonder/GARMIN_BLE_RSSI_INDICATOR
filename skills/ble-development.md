# BLE Development Skill - Garmin Connect IQ

## Overview
Guide for implementing BLE functionality in Monkey C for the BLE_RSSI_INDICATOR app.

## Required Permissions
Manifest already declares `<iq:uses-permission id="BluetoothLowEnergy"/>`
(edit via VS Code "Monkey C: Edit Permissions" if changed).

## Key Modules (verified SDK 9.3.1)
- `Toybox.BluetoothLowEnergy` - Main BLE API (NOT `Toybox.Communications.Ble`)
- `BluetoothLowEnergy.BleDelegate` - Callback base class (`onScanResults`)
- `BluetoothLowEnergy.ScanResult` - Advertisement: `getDeviceName()`, `getRssi()`, `isSameDevice()`, `getServiceUuids()`
- `BluetoothLowEnergy.Device` - Connected/pairing device (GATT)

## Common Patterns

### Scanning for Devices (verified working on epix2)
```monkeyc
import Toybox.BluetoothLowEnergy;

// 1. Delegate forwards results to the view
class MyBleDelegate extends BluetoothLowEnergy.BleDelegate {
    private var _view as MyView;
    function initialize(view as MyView) {
        BleDelegate.initialize();
        _view = view;
    }
    function onScanResults(scanResults as Iterator) as Void {
        for (var r = scanResults.next(); r != null; r = scanResults.next()) {
            if (r instanceof BluetoothLowEnergy.ScanResult) {
                _view.addScanResult(r);
            }
        }
    }
}

// 2. Register once in App.onStart (single shared view instance)
BluetoothLowEnergy.setDelegate(_bleDelegate);

// 3. Start/stop scanning
BluetoothLowEnergy.setScanState(BluetoothLowEnergy.SCAN_STATE_SCANNING);
BluetoothLowEnergy.setScanState(BluetoothLowEnergy.SCAN_STATE_OFF);
```

Dedupe/refresh by `isSameDevice()`; replace the stored result so RSSI stays live.

### Unnamed Devices (verified on epix2)
Many advertisers broadcast no name — `getDeviceName()` returns `null`
(beacons, sensors advertising service data only). This is expected, not a
bug. `ScanResult` has **no address getter**; distinguish unnamed devices
with a fallback label: `getAppearance()` (`app:<n>`), else `(unnamed)`.
See `displayName()` in `BLE_RSSI_INDICATORView`. (A service-UUID display
fallback `svc:<uuid>` was tried 2026-12-15 and reverted the same day at
user request — it broke something on device; do not re-add without
device verification. The persisted lock key still uses the full UUID
internally via `lockKeyFor()`.)

### Persisted Lock (auto re-lock, 2026-12-15)
On lock, an identity key is saved via `Application.Storage`
(`Toybox.Application.Storage` — there is **no** `Toybox.Storage` module;
importing it fails the build). Key derivation (`lockKeyFor()`): device
name (`n:<name>`), else first service UUID (`s:<uuid>`), else appearance
(`a:<n>`). On launch the key is read in `initialize()`; while unlocked,
`maybeAutoLock()` locks automatically when an advertisement matches.
Manual unlock deletes the key. Collision risk: two devices sharing
name/UUID/appearance — acceptable for a single-user tracker.

### RSSI Filtering (verified, updated 2026-12-15)
Raw `getRssi()` jitters between advertisements. Smooth per device with a
**median of the last 5 raw samples** (`pushSample()` / `medianOf()` in
`BLE_RSSI_INDICATORView`): the median rejects single-sample spikes that a
mean or EMA absorbs. This replaced the earlier 2-sample EMA
(`(prev*7 + raw*3)/10`) on 2026-12-15. Keep a parallel filtered array
aligned with the device list plus one sample window per device
(`_sampleWindows`); copy the browsed device's window into `_lockedWindow`
on lock so filtering continues seamlessly. Drive both the numeric
readout and the 5-bar indicator from the filtered value. See
`ui-patterns.md` Signal Strength Visualization for the code. Note:
Monkey C `Array.slice(start, end)` requires both arguments.

### Bar Level: Non-Linear dB Thresholds + Hysteresis (2026-12-15)
dB is logarithmic (10 dB = 10× power), so equal dB steps compress the
strong end. Rising thresholds for levels 1–5 are non-linear: −90, −80,
−72, −67, −62 dBm (gaps 10/8/5/5 dB — wider at the weak end, tighter at
the strong end). `stableBarLevel(filtered, previous)` adds a 3 dB fall
band: rise immediately at the threshold, fall only below threshold − 3 dB,
preventing bar and haptic-cadence flutter at boundaries. Separate state
for browsing (`_displayLevel`) and locked (`_lockedLevel`); seed locked
with `barLevel()` on lock, reset on unlock/clear. See `ui-patterns.md`
Signal Strength Visualization for the code.

### List Hygiene: Sort by Strength + Stale Pruning + Scan Auto-Stop (2026-12-15)
- **Sort by strength**: after each unlocked update, `_devices` /
  `_filteredRssi` / `_sampleWindows` / `_lastSeen` are sorted together by
  filtered RSSI descending (strongest first). `_index` is re-found by
  `isSameDevice()` identity after sorting/pruning so the browsing
  selection stays on the same device instead of jumping rows. Locked
  mode never sorts.
- **Stale pruning**: `_lastSeen[i]` (seconds, `Time.now().value()`) is
  stamped on every advertisement; `pruneStaleDevices()` drops entries
  unseen for >30 s on each unlocked callback (never the locked device).
  Keeps the list honest and bounds memory at the 50-device cap.
- **Scan auto-stop**: `checkScanIdle()` (called from `onUpdate`) stops
  scanning after 60 s with no advertisements, unlocked only — locked
  tracking keeps scanning. `_lastAdvertisementAt` resets in
  `startScan()` and on every `addScanResult`.

### Lock-On Mode (track one device)
Keep scanning, but filter `addScanResult` to the locked device
(`result.isSameDevice(_lockedDevice)` → update stored result + redraw;
ignore all others). START toggles lock/unlock; UP/DOWN browse only when
unlocked. Display locked name + large RSSI. See
`BLE_RSSI_INDICATORView.lockOnCurrent()` / `toggleLock()`.

### Locked-Device Haptic Feedback (added 2026-12-15)
While locked, a `Timer.Timer` pulses `Attention.VibeProfile(50, 100)`
(guarded by `has :vibrate`) at an interval derived from
`barLevel(_lockedFilteredRssi)`: 5→500 ms, 4→900 ms, 3→1500 ms, 2→2200 ms,
1→3200 ms, 0→timer stopped. Stronger signal pulses quicker. The timer
starts in `lockOnCurrent()`, stops in `unlock()` / `clearDevices()` /
`onHide()`, self-stops if a tick finds no locked device, and restarts
itself when the level (hence interval) changes. Haptics fire **only**
while locked — never while browsing unlocked. See `ui-patterns.md`
"Locked-Device RSSI Haptics" for the full pattern. Simulator has no
motor; cadence/feel are device-only verification.

### Connecting to Device
Pair from a `ScanResult` (see SDK `NordicThingy52` sample):
```monkeyc
var device = BluetoothLowEnergy.pairDevice(scanResult);
// Handle BleDelegate.onConnectedStateChanged(device, state)
BluetoothLowEnergy.unpairDevice(device);
```

### Reading RSSI
```monkeyc
// During scanning (no connection needed) — this app's approach:
var rssi = scanResult.getRssi();  // Number, dBm (negative)
var name = scanResult.getDeviceName();  // String or null
```

### GATT Operations
```monkeyc
// Discover services
device.discoverServices({
    :timeout => 5000
});

// Read characteristic
var characteristic = service.getCharacteristic(uuid);
characteristic.readValue({
    :timeout => 5000
});

// Write characteristic
characteristic.writeValue(data, {
    :timeout => 5000,
    :writeType => Ble.WRITE_TYPE_DEFAULT
});

// Notifications
characteristic.setNotify(true, {
    :timeout => 5000
});
```

## Callbacks to Implement
Override methods on a `BluetoothLowEnergy.BleDelegate` subclass:
```monkeyc
function onScanResults(scanResults as Iterator) as Void { ... }
function onConnectedStateChanged(device as Device, state as ConnectionState) as Void { ... }
function onCharacteristicChanged(char as Characteristic, value as ByteArray) as Void { ... }
function onDescriptorWrite(descriptor as Descriptor, status as Status) as Void { ... }
```

## Best Practices for RSSI Indicator
1. **Scan efficiently** - Use filters to reduce battery drain
2. **Handle disconnections** - Implement reconnection logic
3. **Throttle updates** - Don't update UI on every RSSI change
4. **Background considerations** - App may be suspended; save state
5. **Test on device** - Simulator BLE support is limited

## epix gen 2 Specifics
- Supports BLE 5.0
- Good antenna for BLE reception
- Battery capacity allows reasonable scan intervals
- Screen size: 260x260 (consider UI layout)

## Common Issues
- **Permission denied**: Check manifest has `BluetoothLowEnergy`
- **Scan not starting**: Ensure Bluetooth enabled on watch; `setDelegate` called in `onStart`
- **Connection fails**: Check device address, bonding state
- **RSSI not updating**: Verify `onScanResults` override + scanning state; in lock-on mode confirm `isSameDevice` filter matches

## Testing Checklist
- [ ] Scan finds target device
- [ ] Connection establishes
- [ ] RSSI reads correctly (negative dBm values)
- [ ] UI updates with RSSI changes
- [ ] Handles device out of range
- [ ] Handles app background/foreground
- [ ] Battery impact acceptable

## Build & Simulator Notes (verified 2026-12-14)
- Build/run via VS Code **Monkey C: Build** / **Monkey C: Run** (signed `bin/*.prg`); CLI needs `-f monkey.jungle -y <developer_key>`.
- Simulator BLE is mock-only — validate scanning/RSSI on physical `epix2`.
- Simulator window off-screen? Reset `WindowX/WindowY` in `%APPDATA%\Garmin\ConnectIQ\simulator.ini` to `100,100`.
- Timers: use `new Timer.Timer()` + instance `start(callback, ms, repeat)` / `stop()` — no static `Timer.startTimer` exists.

## Simulator BLE Simulation (verified 2026-12-15)
Mock-only, but the full code path runs without runtime errors:
- Launch: `Stopped  0` / `No devices yet`, no IQ error dialog.
- START (`onSelect` → `toggleLock()` → `toggleScan()` on empty list):
  header toggles `Stopped` ↔ `Scanning...`; `setScanState` does not throw.
- UP-hold (`onMenu`): menu opens; `onMenuItem` actions (e.g. Stop Scan)
  execute against the shared view instance.
- UP/DOWN (`onPreviousPage`/`onNextPage`) on an empty list: no throw
  (index guards hold).
- No real advertisements/RSSI in the sim — discovery, `isSameDevice()`
  matching, and lock-on tracking are physical-epix2-only. See
  `tasks-simulator.md` for the build/run sequence and the canonical
  `bin\BLE_RSSI_INDICATOR.prg` filename rule.