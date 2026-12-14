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

#### Setup
```bash
# Build for simulator (default device)
monkeyc -o BLE_RSSI_INDICATOR.prg -m manifest.xml -z resources/*.xml -u source/*.mc

# Run simulator
connectiq sim BLE_RSSI_INDICATOR.prg
```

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
- **Performance**: Runs on x86, much faster than device
- **Display**: Window, not round AMOLED
- **AOD**: Not simulated
- **Battery**: Not simulated

### 3. Device Testing (epix gen 2)
Essential for BLE, performance, real-world validation.

#### Setup
```bash
# Build for epix gen 2 (debug)
monkeyc -o BLE_RSSI_INDICATOR.prg -m manifest.xml -z resources/*.xml -u source/*.mc -d epix2 -g

# Deploy via USB
connectiq deploy BLE_RSSI_INDICATOR.prg

# Or use VS Code: "Monkey C: Run" with device selected
```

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
# Quick regression script
#!/bin/bash
echo "Building for simulator..."
monkeyc -o test_sim.prg -m manifest.xml -z resources/*.xml -u source/*.mc
echo "Building for epix2..."
monkeyc -o test_epix2.prg -m manifest.xml -z resources/*.xml -u source/*.mc -d epix2
echo "Build complete. Deploy test_epix2.prg to device."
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
# Production build (optimized, no debug)
monkeyc -o BLE_RSSI_INDICATOR.prg -m manifest.xml -z resources/*.xml -u source/*.mc -d epix2 -r

# Create .iq file for store
connectiq package -m manifest.xml -o BLE_RSSI_INDICATOR.iq
```