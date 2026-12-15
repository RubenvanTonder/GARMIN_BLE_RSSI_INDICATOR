# Device Optimization Skill - Garmin epix gen 2

## Device Specifications
- **Model**: epix (Gen 2) / epix Pro
- **Screen**: 416 x 416 panel (`round-416x416` family); 260 x 260 logical
  drawable size reported by `Dc.getWidth()/getHeight()` — verify per
  device in `compiler.json` (`resolution` field), not from marketing specs
- **Processor**: Sony CXD5602 (Cortex-M4F @ 120 MHz)
- **Memory**: 64 MB RAM, 32 MB storage for apps
- **BLE**: Bluetooth 5.0 / BLE 5.0
- **Sensors**: GPS, HR, Pulse Ox, Compass, Barometer, Accelerometer, Gyroscope
- **Battery**: Up to 16 days (smartwatch), 42 hrs (GPS)
- **API Level**: 7.0.0+ (min 5.0.0 for this app)

## Expanding to Other Watches (verified 2026-12-15, SDK 9.3.1)
Device truth lives in `%APPDATA%\Garmin\ConnectIQ\Devices\<id>\compiler.json`
(`resolution`, `deviceFamily`, `deviceGroup`, `launcherIcon`). Two
different "same display" meanings — do not conflate them:

### Same logical size as epix2 (416x416 panel, 60x60 launcher, API 5.2)
Zero layout risk — identical drawable size and launcher size:
`epix2` (current), `epix2pro47mm`, `fr265`, `d2mach1`. All four are in
`manifest.xml` products and build-verified 2026-12-15.

### True 260x260 panel (`round-260x260` family, 40x40 launcher, API 5.2)
`fenix7`, `fenix7pro`, `fenix7pronowifi`, `fr255`, `fr255m`, `fr955`.
Layout adapts (all positions are `dc.getWidth()/getHeight()`
percentages) but fixed-pixel elements (bar widths/heights, icon sizes)
render relatively larger, and the 60x60 launcher icon scales down to
40x40. Verify each in the simulator before shipping. Older API 3.x
260x260 devices (fenix6, vivoactive4, approachs62…) are excluded by
`minApiLevel 5.0.0`.

### Other 416x416 variants (not yet added)
API 6.0: `approachs7243mm`, `fenix843mm`, `fenix943mm`, `fenix9pro43mm`,
`fenixe`, `instinct3amoled50mm` (60x60 launcher). API 5.0 with 70x70
launcher: `venu2`, `venu2plus` (icon scales up).

### Expansion procedure
1. Add `<iq:product id="<deviceId>"/>` entries to `manifest.xml`
   (prefer VS Code "Monkey C: Edit Products"; manual addition works —
   verified 2026-12-15).
2. Build per device (one `.prg` per target). VS Code tasks exist for
   all four current targets: `Build Project` (epix2, default),
   `Build epix2pro47mm`, `Build fr265`, `Build d2mach1` — each outputs
   `bin\BLE_RSSI_INDICATOR_<deviceId>.prg` (epix2: `bin\BLE_RSSI_INDICATOR.prg`).
   CLI equivalent:
   `monkeyc.bat -g -w -d <deviceId> -f monkey.jungle -o bin\BLE_RSSI_INDICATOR_<deviceId>.prg -y <developer_key>`
3. Simulate each new device (`monkeydo.bat <prg> <deviceId>`) and check
   layout/icons; deploy per-device `.prg` to that watch.
4. Launcher icon: 60x60 matches the 416 family; 40x40/70x70 families
   scale it (acceptable) or supply a per-family drawable if desired.

## Performance Optimization

### Memory Management
```monkeyc
// Reuse objects instead of creating new ones
var rssiLabel = "";  // Reuse string buffer
function updateRssi(rssi) {
    rssiLabel = "RSSI: " + rssi + " dBm";  // Reassign, not new String()
    requestUpdate();
}

// Free bitmaps when not needed
function onHide() {
    if (backgroundBitmap) {
        backgroundBitmap = null;  // Allow GC
    }
}
```

### CPU Efficiency
- **Minimize onUpdate work** - Only draw what changed
- **Use requestUpdate()** - Not continuous timers for UI
- **Batch BLE operations** - Don't scan continuously
- **Throttle sensor reads** - GPS/HR at reasonable intervals

### Battery Optimization
```monkeyc
// Scan intervals - balance responsiveness vs battery
var SCAN_DURATION = 5000;    // 5 seconds active scan
var SCAN_INTERVAL = 30000;   // 30 seconds between scans

// Adaptive scanning
if (deviceFound) {
    SCAN_INTERVAL = 60000;   // Slow down when connected
} else {
    SCAN_INTERVAL = 15000;   // Faster when searching
}
```

## Display Optimization (AMOLED)

### Always-On Display (AOD)
```monkeyc
function onEnterSleep() {
    // Simplify UI for AOD
    showSimplifiedView = true;
    requestUpdate();
}

function onExitSleep() {
    showSimplifiedView = false;
    requestUpdate();
}

function onUpdate(dc) {
    View.onUpdate(dc);
    if (showSimplifiedView) {
        drawMinimalRssi(dc);  // Just number, no animations
    } else {
        drawFullRssi(dc);     // Bars, animations, details
    }
}
```

### High Contrast for Sunlight
```monkeyc
// Use high contrast colors
var RSSI_GOOD = Graphics.COLOR_GREEN;      // 0x00FF00
var RSSI_OK = Graphics.COLOR_YELLOW;       // 0xFFFF00
var RSSI_POOR = Graphics.COLOR_ORANGE;     // 0xFFA500
var RSSI_BAD = Graphics.COLOR_RED;         // 0xFF0000
var BG_COLOR = Graphics.COLOR_BLACK;       // 0x000000 (AMOLED true black)
var TEXT_COLOR = Graphics.COLOR_WHITE;     // 0xFFFFFF
```

## BLE Optimization for epix gen 2

### Scan Parameters
```monkeyc
// BLE 5.0 extended advertising support
var scanParams = {
    :timeout => 5000,
    :filter => {
        :serviceUuids => [ :uuid_180d ],  // Target specific service
        :manufacturerId => 0x004C         // Apple example
    },
    :phy => Ble.PHY_LE_1M,  // or PHY_LE_2M, PHY_LE_CODED
    :scanType => Ble.SCAN_TYPE_ACTIVE
};
```

### Connection Parameters
```monkeyc
// Request optimal connection parameters for RSSI monitoring
var connParams = {
    :minInterval => 200,   // 250ms (200 * 1.25ms)
    :maxInterval => 400,   // 500ms
    :latency => 0,
    :timeout => 500        // 5 seconds
};
device.requestConnectionParameters(connParams);
```

### RSSI Reading Strategy
```monkeyc
import Toybox.Timer;

// Read RSSI periodically, not continuously.
// NOTE: Timer.Timer is a class — use instance start/stop, never static calls.
var rssiTimer = null;
var RSSI_READ_INTERVAL = 1000;  // 1 second

function startRssiMonitoring(device) {
    rssiTimer = new Timer.Timer();
    rssiTimer.start(method(:onRssiTick), RSSI_READ_INTERVAL, true);
}

function onRssiTick() as Void {
    device.readRemoteRssi();
}

function stopRssiMonitoring() {
    if (rssiTimer != null) {
        rssiTimer.stop();
        rssiTimer = null;
    }
}

Ble.onRssiRead = method(device, rssi, status) {
    if (status == Ble.STATUS_SUCCESS) {
        updateRssiDisplay(rssi);
    }
};
```

## Storage Optimization

### Settings Persistence
```monkeyc
using Toybox.Application;

// Save settings
function saveSettings(settings) {
    Application.setAppProperty("settings", settings);
}

// Load settings
function loadSettings() {
    return Application.getAppProperty("settings") ?? getDefaultSettings();
}
```

### Logging (Minimal)
```monkeyc
// Only log errors in production
function logError(msg) {
    if (DEBUG_BUILD) { System.println("ERROR: " + msg); }
}

// Use System.println sparingly - impacts performance
```

## Testing on epix gen 2

### Simulator vs Device Differences
| Feature | Simulator | Device |
|---------|-----------|--------|
| BLE Scan | Limited/Mock | Full hardware |
| BLE Connect | Mock | Real |
| RSSI Values | Simulated | Real dBm |
| GPS | Simulated | Real |
| Sensors | Simulated | Real |
| Performance | Fast x86 | Cortex-M4F |
| Display | Window | AMOLED round |
| AOD | Not simulated | Real |

### Device Testing Checklist
- [ ] BLE scan finds devices
- [ ] Connection establishes reliably
- [ ] RSSI updates in real-time
- [ ] UI responsive at 60fps (or 30fps AOD)
- [ ] Battery drain acceptable (<5%/hour scanning)
- [ ] Works in bright sunlight
- [ ] Works in AOD mode
- [ ] Handles wrist gestures (raise to wake)
- [ ] Survives app suspend/resume
- [ ] Handles Bluetooth toggle off/on

## Common epix gen 2 Issues

### "App Not Responding" (ANR)
- Keep onUpdate under 16ms (60fps) or 33ms (30fps)
- Move heavy work to background (limited in Monkey C)
- Use Timer for periodic work, not busy loops

### BLE Disconnections
- Implement auto-reconnect with backoff
- Handle `Ble.STATUS_CONNECTION_TERMINATED`
- Save bonded device list for quick reconnect

### Memory Pressure
- Monitor with `System.getFreeMemory()`
- Avoid large bitmap allocations
- Null out references in onHide

### Build for Device
Use VS Code **Monkey C: Build** (signed with developer key). CLI equivalent:
```bash
# Release build (no debug symbols, optimized)
monkeyc -o bin/BLE_RSSI_INDICATOR.prg -f monkey.jungle -y <developer_key> -d epix2 -r -w

# Debug build (with symbols, for debugging)
monkeyc -o bin/BLE_RSSI_INDICATOR.prg -f monkey.jungle -y <developer_key> -d epix2 -g -w
```

## API Level Considerations
- **Min API 5.0.0**: Basic BLE, WatchUi
- **API 6.0.0+**: Improved BLE, Glide UI
- **API 7.0.0+**: epix gen 2 native, BLE 5.0 features
- Use feature detection: `if (Ble.hasFeature(Ble.FEATURE_EXTENDED_ADVERTISING))`

## Resources
- Garmin Connect IQ SDK Documentation
- Monkey C API Reference
- epix gen 2 Product Page (developer.garmin.com)
- Connect IQ Store Guidelines