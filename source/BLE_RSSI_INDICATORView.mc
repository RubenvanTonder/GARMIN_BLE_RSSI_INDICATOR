import Toybox.BluetoothLowEnergy;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class BLE_RSSI_INDICATORView extends WatchUi.View {

    private var _devices as Array<BluetoothLowEnergy.ScanResult>;
    private var _filteredRssi as Array<Number>;
    private var _index as Number;
    private var _scanning as Boolean;
    private var _lockedDevice as BluetoothLowEnergy.ScanResult?;
    private var _lockedFilteredRssi as Number;

    function initialize() {
        View.initialize();
        _devices = [];
        _filteredRssi = [];
        _index = 0;
        _scanning = false;
        _lockedDevice = null;
        _lockedFilteredRssi = 0;
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        setLayout(Rez.Layouts.MainLayout(dc));
    }

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        View.onUpdate(dc);
        var width = dc.getWidth();
        var height = dc.getHeight();

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var header = _scanning ? "Scanning..." : "Stopped";
        if (_lockedDevice != null) {
            header = "LOCKED";
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * 0.18, Graphics.FONT_TINY,
            header + "  " + _devices.size(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        if (_lockedDevice != null) {
            dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
            dc.drawText(width / 2, height * 0.38, Graphics.FONT_SMALL,
                displayName(_lockedDevice),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(width / 2, height * 0.52, Graphics.FONT_LARGE,
                _lockedFilteredRssi + " dBm",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            drawBars(dc, width, (height * 62) / 100, _lockedFilteredRssi);
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(width / 2, height * 0.70, Graphics.FONT_XTINY,
                "Tracking device...",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (_devices.size() == 0) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(width / 2, height * 0.42, Graphics.FONT_SMALL,
                "No devices yet",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            if (_index >= _devices.size()) {
                _index = _devices.size() - 1;
            }
            if (_index < 0) {
                _index = 0;
            }
            var device = _devices[_index];
            var filtered = device.getRssi();
            if (_index < _filteredRssi.size()) {
                filtered = _filteredRssi[_index];
            }
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(width / 2, height * 0.38, Graphics.FONT_SMALL,
                displayName(device),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(width / 2, height * 0.52, Graphics.FONT_MEDIUM,
                filtered + " dBm",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            drawBars(dc, width, (height * 62) / 100, filtered);
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(width / 2, height * 0.70, Graphics.FONT_XTINY,
                (_index + 1) + " / " + _devices.size(),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        if (_lockedDevice != null) {
            dc.drawText(width / 2, height * 0.78, Graphics.FONT_XTINY,
                "START: Unlock",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.drawText(width / 2, height * 0.78, Graphics.FONT_XTINY,
                "START: Lock  UP/DOWN: Browse",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        dc.drawText(width / 2, height * 0.88, Graphics.FONT_XTINY,
            "UP-hold: Menu",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function onHide() as Void {
    }

    function displayName(device as BluetoothLowEnergy.ScanResult) as String {
        var name = device.getDeviceName();
        if (name != null) {
            return name;
        }
        try {
            var uuids = device.getServiceUuids();
            var first = uuids.next();
            if (first != null) {
                return "svc:" + first.toString();
            }
        } catch (e) {
        }
        var appearance = device.getAppearance();
        if (appearance != 0) {
            return "app:" + appearance;
        }
        return "(unnamed)";
    }

    function addScanResult(result as BluetoothLowEnergy.ScanResult) as Void {
        var raw = result.getRssi();
        if (_lockedDevice != null) {
            if (result.isSameDevice(_lockedDevice)) {
                _lockedDevice = result;
                _lockedFilteredRssi = filterRssi(_lockedFilteredRssi, raw);
                for (var i = 0; i < _devices.size(); i++) {
                    if (result.isSameDevice(_devices[i])) {
                        _devices[i] = result;
                        _filteredRssi[i] = _lockedFilteredRssi;
                        break;
                    }
                }
                WatchUi.requestUpdate();
            }
            return;
        }
        for (var i = 0; i < _devices.size(); i++) {
            if (result.isSameDevice(_devices[i])) {
                _devices[i] = result;
                if (i < _filteredRssi.size()) {
                    _filteredRssi[i] = filterRssi(_filteredRssi[i], raw);
                } else {
                    _filteredRssi.add(raw);
                }
                WatchUi.requestUpdate();
                return;
            }
        }
        if (_devices.size() >= 50) {
            return;
        }
        _devices.add(result);
        _filteredRssi.add(raw);
        WatchUi.requestUpdate();
    }

    function filterRssi(previous as Number, raw as Number) as Number {
        if (previous == 0) {
            return raw;
        }
        return (previous * 7 + raw * 3) / 10;
    }

    function barLevel(filtered as Number) as Number {
        if (filtered >= -55) {
            return 5;
        } else if (filtered >= -65) {
            return 4;
        } else if (filtered >= -75) {
            return 3;
        } else if (filtered >= -85) {
            return 2;
        } else if (filtered >= -95) {
            return 1;
        }
        return 0;
    }

    function barColor(level as Number) as Number {
        if (level == 1) {
            return Graphics.COLOR_RED;
        } else if (level == 2) {
            return Graphics.COLOR_ORANGE;
        } else if (level == 3) {
            return Graphics.COLOR_YELLOW;
        } else if (level == 4) {
            return Graphics.COLOR_GREEN;
        } else if (level == 5) {
            return Graphics.COLOR_GREEN;
        }
        return Graphics.COLOR_DK_GRAY;
    }

    function drawBars(dc as Dc, width as Number, y as Number, filtered as Number) as Void {
        var level = barLevel(filtered);
        var barWidth = 18;
        var gap = 6;
        var totalWidth = 5 * barWidth + 4 * gap;
        var startX = (width - totalWidth) / 2;
        for (var i = 0; i < 5; i++) {
            var barLevelNum = i + 1;
            var height = 10 + i * 3;
            if (barLevelNum <= level) {
                dc.setColor(barColor(barLevelNum), Graphics.COLOR_TRANSPARENT);
            } else {
                dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            }
            dc.fillRectangle(startX + i * (barWidth + gap), y - height, barWidth, height);
        }
    }

    function lockOnCurrent() as Void {
        if (_devices.size() == 0) {
            return;
        }
        if (_index >= _devices.size()) {
            _index = _devices.size() - 1;
        }
        if (_index < 0) {
            _index = 0;
        }
        _lockedDevice = _devices[_index];
        _lockedFilteredRssi = _lockedDevice.getRssi();
        if (_index < _filteredRssi.size()) {
            _lockedFilteredRssi = _filteredRssi[_index];
        }
        if (!_scanning) {
            startScan();
        }
        WatchUi.requestUpdate();
    }

    function unlock() as Void {
        _lockedDevice = null;
        _lockedFilteredRssi = 0;
        WatchUi.requestUpdate();
    }

    function toggleLock() as Void {
        if (_lockedDevice != null) {
            unlock();
        } else if (_devices.size() > 0) {
            lockOnCurrent();
        } else {
            toggleScan();
        }
    }

    function isLocked() as Boolean {
        return _lockedDevice != null;
    }

    function nextResult() as Void {
        if (_index < _devices.size() - 1) {
            _index++;
            WatchUi.requestUpdate();
        }
    }

    function previousResult() as Void {
        if (_index > 0) {
            _index--;
            WatchUi.requestUpdate();
        }
    }

    function startScan() as Void {
        BluetoothLowEnergy.setScanState(BluetoothLowEnergy.SCAN_STATE_SCANNING);
        _scanning = true;
        WatchUi.requestUpdate();
    }

    function stopScan() as Void {
        BluetoothLowEnergy.setScanState(BluetoothLowEnergy.SCAN_STATE_OFF);
        _scanning = false;
        WatchUi.requestUpdate();
    }

    function toggleScan() as Void {
        if (_scanning) {
            stopScan();
        } else {
            startScan();
        }
    }

    function clearDevices() as Void {
        _devices = [];
        _filteredRssi = [];
        _index = 0;
        _lockedDevice = null;
        _lockedFilteredRssi = 0;
        WatchUi.requestUpdate();
    }

    function isScanning() as Boolean {
        return _scanning;
    }
}
