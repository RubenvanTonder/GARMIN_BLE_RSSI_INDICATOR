# BLE Development Skill - Garmin Connect IQ

## Overview
Guide for implementing BLE functionality in Monkey C for the BLE_RSSI_INDICATOR app.

## Required Permissions
Add to `manifest.xml` via "Monkey C: Edit Permissions":
```xml
<iq:permission name="communications_ble" />
```

## Key Modules
- `Toybox.Communications.Ble` - Main BLE API
- `Toybox.Communications.Ble.BleDevice` - Represents a BLE device
- `Toybox.Communications.Ble.BleService` - GATT service
- `Toybox.Communications.Ble.BleCharacteristic` - GATT characteristic

## Common Patterns

### Scanning for Devices
```monkeyc
using Toybox.Communications.Ble;

var scanner = Ble.startScan({
    :timeout => 10000,  // 10 seconds
    :filter => {
        :serviceUuids => [ :uuid_180d ]  // Heart Rate service example
    }
});

// Handle results via Ble.onScanResult callback
```

### Connecting to Device
```monkeyc
var device = Ble.getDevice(deviceAddress);
device.connect({
    :timeout => 10000,
    :autoConnect => false
});

// Handle connection via Ble.onConnectionStateChange
```

### Reading RSSI
```monkeyc
// RSSI available on connected device
var rssi = device.getRssi();  // Returns Int (dBm)

// Or during scan
Ble.onScanResult = method(device, rssi, advData) {
    // rssi is available here during scan
}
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
```monkeyc
// In your delegate or app class
Ble.onScanResult = method(device, rssi, advData) { ... }
Ble.onConnectionStateChange = method(device, state) { ... }
Ble.onServicesDiscovered = method(device, status) { ... }
Ble.onCharacteristicRead = method(device, characteristic, status) { ... }
Ble.onCharacteristicWrite = method(device, characteristic, status) { ... }
Ble.onCharacteristicChanged = method(device, characteristic) { ... }
Ble.onRssiRead = method(device, rssi, status) { ... }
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
- **Permission denied**: Check manifest has `communications_ble`
- **Scan not starting**: Ensure Bluetooth enabled on watch
- **Connection fails**: Check device address, bonding state
- **RSSI not updating**: Verify `onRssiRead` callback registered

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