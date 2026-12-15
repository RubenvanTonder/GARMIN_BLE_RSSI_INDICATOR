import Toybox.Application;
import Toybox.Attention;
import Toybox.BluetoothLowEnergy;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

class BLE_RSSI_INDICATORView extends WatchUi.View {

    private var _devices as Array<BluetoothLowEnergy.ScanResult>;
    private var _filteredRssi as Array<Number>;
    private var _sampleWindows as Array<Array<Number>>;
    private var _lastSeen as Array<Number>;
    private var _index as Number;
    private var _scanning as Boolean;
    private var _lockedDevice as BluetoothLowEnergy.ScanResult?;
    private var _lockedFilteredRssi as Number;
    private var _lockedWindow as Array<Number>;
    private var _hapticTimer as Timer.Timer?;
    private var _hapticIntervalMs as Number;
    private var _displayLevel as Number;
    private var _lockedLevel as Number;
    private var _lastAdvertisementAt as Number;
    private var _savedLockKey as String?;

    function initialize() {
        View.initialize();
        _devices = [];
        _filteredRssi = [];
        _sampleWindows = [];
        _lastSeen = [];
        _index = 0;
        _scanning = false;
        _lockedDevice = null;
        _lockedFilteredRssi = 0;
        _lockedWindow = [];
        _hapticTimer = null;
        _hapticIntervalMs = 0;
        _displayLevel = 0;
        _lockedLevel = 0;
        _lastAdvertisementAt = 0;
        _savedLockKey = Application.Storage.getValue("lockedKey") as String?;
    }

    // No XML layout: onUpdate() clears and draws everything itself.
    // (MainLayout + monkey.png were dead weight — removed 2026-12-15.)
    function onLayout(dc as Dc) as Void {
    }

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        View.onUpdate(dc);
        checkScanIdle();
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
            dc.drawText(width / 2, height * 0.30, Graphics.FONT_SMALL,
                displayName(_lockedDevice),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(width / 2, height * 0.44, Graphics.FONT_LARGE,
                _lockedFilteredRssi + " dBm",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            drawBars(dc, width, (height * 62) / 100, _lockedFilteredRssi, true);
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
            drawDeviceList(dc, width, height);
        }

        drawButtonIcons(dc, width, height);
    }

    // Sliding 3-row window over the device list. The selected row
    // (_index) is highlighted; the window slides by one when the
    // selection reaches an edge, swapping in the next device.
    function drawDeviceList(dc as Dc, width as Number, height as Number) as Void {
        if (_index >= _devices.size()) {
            _index = _devices.size() - 1;
        }
        if (_index < 0) {
            _index = 0;
        }
        var count = _devices.size();
        var start = _index - 1;
        if (start < 0) {
            start = 0;
        }
        if (start + 3 > count) {
            start = count - 3;
        }
        if (start < 0) {
            start = 0;
        }
        var rows = count - start;
        if (rows > 3) {
            rows = 3;
        }
        var rowY0 = (height * 34) / 100;
        var rowH = (height * 15) / 100;
        for (var r = 0; r < rows; r++) {
            var i = start + r;
            var y = rowY0 + r * rowH;
            var selected = (i == _index);
            var device = _devices[i];
            var filtered = device.getRssi();
            if (i < _filteredRssi.size()) {
                filtered = _filteredRssi[i];
            }
            if (selected) {
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            } else {
                dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            }
            dc.drawText(width / 2, y - 8, Graphics.FONT_XTINY,
                displayName(device),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(width / 2, y + 10, Graphics.FONT_XTINY,
                filtered + " dBm",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            drawMiniBars(dc, (width * 78) / 100, y + 2, filtered);
        }
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * 0.82, Graphics.FONT_XTINY,
            (_index + 1) + " / " + count,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Compact 5-bar indicator for list rows (no hysteresis state;
    // uses the pure barLevel mapping).
    function drawMiniBars(dc as Dc, cx as Number, cy as Number, filtered as Number) as Void {
        var level = barLevel(filtered);
        var barW = 7;
        var gap = 3;
        var total = 5 * barW + 4 * gap;
        var startX = cx - total / 2;
        for (var i = 0; i < 5; i++) {
            var h = 5 + i * 2;
            if (i + 1 <= level) {
                dc.setColor(barColor(i + 1), Graphics.COLOR_TRANSPARENT);
            } else {
                dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            }
            dc.fillRectangle(startX + i * (barW + gap), cy - h, barW, h);
        }
    }

    // Icons at the physical button edges (epix2: UP left-upper, DOWN
    // left-lower). START state icon sits top-right as a status indicator:
    // green play when stopped, red lock when scanning, orange key when
    // locked. UP/DOWN arrows show only while unlocked (hidden when
    // locked, since browsing is disabled then). Replaces hint text.
    function drawButtonIcons(dc as Dc, width as Number, height as Number) as Void {
        if (_lockedDevice == null) {
            drawArrow(dc, (width * 10) / 100, (height * 34) / 100, true, Graphics.COLOR_WHITE);
            drawArrow(dc, (width * 10) / 100, (height * 66) / 100, false, Graphics.COLOR_WHITE);
        }
        var ix = (width * 82) / 100;
        var iy = (height * 18) / 100;
        if (_lockedDevice != null) {
            drawUnlockIcon(dc, ix, iy, Graphics.COLOR_ORANGE);
        } else if (_scanning) {
            drawLockIcon(dc, ix, iy, Graphics.COLOR_RED);
        } else {
            drawPlayIcon(dc, ix, iy, Graphics.COLOR_GREEN);
        }
    }

    function drawArrow(dc as Dc, cx as Number, cy as Number, up as Boolean, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var s = 9;
        var dy = (s * 6) / 10;
        if (up) {
            dc.fillPolygon([[cx, cy - s], [cx - s, cy + dy], [cx + s, cy + dy]]);
        } else {
            dc.fillPolygon([[cx, cy + s], [cx - s, cy - dy], [cx + s, cy - dy]]);
        }
    }

    function drawPlayIcon(dc as Dc, cx as Number, cy as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var s = 10;
        var dx = (s * 7) / 10;
        dc.fillPolygon([[cx - dx, cy - s], [cx - dx, cy + s], [cx + s, cy]]);
    }

    function drawLockIcon(dc as Dc, cx as Number, cy as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var w = 16;
        var h = 12;
        dc.fillRectangle(cx - w / 2, cy - h / 2 + 3, w, h);
        dc.drawArc(cx, cy - h / 2 + 3, w / 2, Graphics.ARC_CLOCKWISE, 180, 360);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy + 3, 3);
    }

    // Key glyph: circular bow (ring) upper-left, diagonal shaft to
    // lower-right, two teeth. Reads as "unlocked" at 16px where a
    // partial-arc padlock did not.
    function drawUnlockIcon(dc as Dc, cx as Number, cy as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var bowX = cx - 5;
        var bowY = cy - 5;
        dc.drawCircle(bowX, bowY, 5);
        dc.drawCircle(bowX, bowY, 3);
        dc.drawLine(bowX + 3, bowY + 3, cx + 8, cy + 8);
        dc.drawLine(bowX + 3, bowY + 4, cx + 8, cy + 9);
        dc.drawLine(cx + 4, cy + 4, cx + 4, cy + 9);
        dc.drawLine(cx + 8, cy + 8, cx + 8, cy + 12);
    }

    function onHide() as Void {
        stopHaptics();
    }

    function displayName(device as BluetoothLowEnergy.ScanResult) as String {
        var name = device.getDeviceName();
        if (name != null) {
            return name;
        }
        var appearance = device.getAppearance();
        if (appearance != 0) {
            return "app:" + appearance;
        }
        return "(unnamed)";
    }

    function addScanResult(result as BluetoothLowEnergy.ScanResult) as Void {
        var raw = result.getRssi();
        var now = Time.now().value();
        _lastAdvertisementAt = now;
        if (_lockedDevice != null) {
            if (result.isSameDevice(_lockedDevice)) {
                _lockedDevice = result;
                _lockedFilteredRssi = pushSample(_lockedWindow, raw);
                for (var i = 0; i < _devices.size(); i++) {
                    if (result.isSameDevice(_devices[i])) {
                        _devices[i] = result;
                        _filteredRssi[i] = _lockedFilteredRssi;
                        if (i < _lastSeen.size()) {
                            _lastSeen[i] = now;
                        }
                        break;
                    }
                }
                WatchUi.requestUpdate();
            }
            return;
        }
        pruneStaleDevices(now);
        for (var i = 0; i < _devices.size(); i++) {
            if (result.isSameDevice(_devices[i])) {
                _devices[i] = result;
                if (i < _sampleWindows.size()) {
                    _filteredRssi[i] = pushSample(_sampleWindows[i], raw);
                } else {
                    _filteredRssi.add(raw);
                }
                if (i < _lastSeen.size()) {
                    _lastSeen[i] = now;
                }
                sortDevicesByStrength();
                if (maybeAutoLock(result)) {
                    return;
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
        _sampleWindows.add([raw]);
        _lastSeen.add(now);
        sortDevicesByStrength();
        if (maybeAutoLock(result)) {
            return;
        }
        WatchUi.requestUpdate();
    }

    // Drop devices not seen for >30 s (never the locked device).
    // Keeps the list honest and bounds memory. Selection follows
    // the selected device across removals.
    function pruneStaleDevices(now as Number) as Void {
        var STALE_AFTER_SEC = 30;
        var selected = null;
        if (_index >= 0 && _index < _devices.size()) {
            selected = _devices[_index];
        }
        for (var i = _devices.size() - 1; i >= 0; i--) {
            if (i < _lastSeen.size() && now - _lastSeen[i] > STALE_AFTER_SEC) {
                if (_lockedDevice != null && _devices[i].isSameDevice(_lockedDevice)) {
                    continue;
                }
                _devices.remove(_devices[i]);
                if (i < _filteredRssi.size()) {
                    _filteredRssi.remove(_filteredRssi[i]);
                }
                if (i < _sampleWindows.size()) {
                    _sampleWindows.remove(_sampleWindows[i]);
                }
                if (i < _lastSeen.size()) {
                    _lastSeen.remove(_lastSeen[i]);
                }
            }
        }
        if (selected != null) {
            for (var j = 0; j < _devices.size(); j++) {
                if (_devices[j].isSameDevice(selected)) {
                    _index = j;
                    break;
                }
            }
        }
        if (_index >= _devices.size()) {
            _index = _devices.size() - 1;
        }
        if (_index < 0) {
            _index = 0;
        }
    }

    // Sort devices by filtered RSSI, strongest first. The three
    // parallel arrays move together; _index is re-found by device
    // identity so browsing selection does not jump around.
    function sortDevicesByStrength() as Void {
        var selected = null;
        if (_index >= 0 && _index < _devices.size()) {
            selected = _devices[_index];
        }
        var n = _devices.size();
        for (var i = 0; i < n; i++) {
            for (var j = i + 1; j < n; j++) {
                if (_filteredRssi[j] > _filteredRssi[i]) {
                    var td = _devices[i]; _devices[i] = _devices[j]; _devices[j] = td;
                    var tf = _filteredRssi[i]; _filteredRssi[i] = _filteredRssi[j]; _filteredRssi[j] = tf;
                    if (i < _sampleWindows.size() && j < _sampleWindows.size()) {
                        var tw = _sampleWindows[i]; _sampleWindows[i] = _sampleWindows[j]; _sampleWindows[j] = tw;
                    }
                    if (i < _lastSeen.size() && j < _lastSeen.size()) {
                        var tl = _lastSeen[i]; _lastSeen[i] = _lastSeen[j]; _lastSeen[j] = tl;
                    }
                }
            }
        }
        if (selected != null) {
            for (var k = 0; k < _devices.size(); k++) {
                if (_devices[k].isSameDevice(selected)) {
                    _index = k;
                    break;
                }
            }
        }
    }

    // Battery guard: stop scanning after 60 s with no advertisements
    // (unlocked only — locked tracking must keep scanning).
    function checkScanIdle() as Void {
        if (!_scanning || _lockedDevice != null) {
            return;
        }
        if (_lastAdvertisementAt > 0 && Time.now().value() - _lastAdvertisementAt > 60) {
            stopScan();
        }
    }

    // Median of the last 5 raw samples. Rejects single-sample spikes
    // that a mean/EMA would absorb. Window is mutated in place
    // (oldest sample dropped once full); returns the median, or the
    // raw sample itself while the window is still filling.
    function pushSample(window as Array<Number>, raw as Number) as Number {
        window.add(raw);
        while (window.size() > 5) {
            window.remove(window[0]);
        }
        return medianOf(window);
    }

    function medianOf(window as Array<Number>) as Number {
        var sorted = window.slice(0, window.size());
        var n = sorted.size();
        for (var i = 0; i < n; i++) {
            for (var j = i + 1; j < n; j++) {
                if (sorted[j] < sorted[i]) {
                    var tmp = sorted[i];
                    sorted[i] = sorted[j];
                    sorted[j] = tmp;
                }
            }
        }
        if (n % 2 == 1) {
            return sorted[n / 2];
        }
        return (sorted[n / 2 - 1] + sorted[n / 2]) / 2;
    }

    // Rising thresholds in dBm for levels 1..5. dB is logarithmic
    // (10 dB = 10x power), so equal dB steps compress the strong end.
    // Gaps widen toward the weak end (10/8/5/5 dB) for resolution
    // where peak-hunting happens.
    function barLevel(filtered as Number) as Number {
        if (filtered >= -62) {
            return 5;
        } else if (filtered >= -67) {
            return 4;
        } else if (filtered >= -72) {
            return 3;
        } else if (filtered >= -80) {
            return 2;
        } else if (filtered >= -90) {
            return 1;
        }
        return 0;
    }

    function risingThreshold(level as Number) as Number {
        if (level >= 5) {
            return -62;
        } else if (level == 4) {
            return -67;
        } else if (level == 3) {
            return -72;
        } else if (level == 2) {
            return -80;
        } else if (level == 1) {
            return -90;
        }
        return 0;
    }

    // Hysteresis: rise immediately at the threshold, fall only after
    // dropping HYSTERESIS_DB below it. Prevents bar/cadence flutter
    // when filtered RSSI hovers at a threshold.
    function stableBarLevel(filtered as Number, previous as Number) as Number {
        var HYSTERESIS_DB = 3;
        var level = previous;
        while (level < 5 && filtered >= risingThreshold(level + 1)) {
            level++;
        }
        while (level > 0 && filtered < risingThreshold(level) - HYSTERESIS_DB) {
            level--;
        }
        return level;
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

    function drawBars(dc as Dc, width as Number, y as Number, filtered as Number, locked as Boolean) as Void {
        var level;
        if (locked) {
            _lockedLevel = stableBarLevel(filtered, _lockedLevel);
            level = _lockedLevel;
        } else {
            _displayLevel = stableBarLevel(filtered, _displayLevel);
            level = _displayLevel;
        }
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
        if (_index < _sampleWindows.size()) {
            _lockedWindow = _sampleWindows[_index].slice(0, _sampleWindows[_index].size());
        } else {
            _lockedWindow = [_lockedFilteredRssi];
        }
        if (!_scanning) {
            startScan();
        }
        _lockedLevel = barLevel(_lockedFilteredRssi);
        _savedLockKey = lockKeyFor(_lockedDevice);
        Application.Storage.setValue("lockedKey", _savedLockKey);
        startHaptics();
        WatchUi.requestUpdate();
    }

    // Stable identity for persistence. ScanResult has no address
    // getter, so derive from name, else first service UUID, else
    // appearance. Two distinct devices sharing all three would
    // collide — acceptable for a single-user tracker.
    function lockKeyFor(device as BluetoothLowEnergy.ScanResult) as String {
        var name = device.getDeviceName();
        if (name != null && name.length() > 0) {
            return "n:" + name;
        }
        try {
            var uuids = device.getServiceUuids();
            var first = uuids.next();
            if (first != null) {
                return "s:" + first.toString();
            }
        } catch (e) {
        }
        return "a:" + device.getAppearance();
    }

    // Auto-lock when an advertisement matches the saved identity.
    function maybeAutoLock(result as BluetoothLowEnergy.ScanResult) as Boolean {
        if (_savedLockKey == null || _lockedDevice != null) {
            return false;
        }
        if (lockKeyFor(result).equals(_savedLockKey)) {
            for (var i = 0; i < _devices.size(); i++) {
                if (_devices[i].isSameDevice(result)) {
                    _index = i;
                    break;
                }
            }
            lockOnCurrent();
            return true;
        }
        return false;
    }

    function unlock() as Void {
        _lockedDevice = null;
        _lockedFilteredRssi = 0;
        _lockedWindow = [];
        _lockedLevel = 0;
        _savedLockKey = null;
        Application.Storage.deleteValue("lockedKey");
        stopHaptics();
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
        _lastAdvertisementAt = Time.now().value();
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
        _sampleWindows = [];
        _lastSeen = [];
        _index = 0;
        _lockedDevice = null;
        _lockedFilteredRssi = 0;
        _lockedWindow = [];
        _lockedLevel = 0;
        stopHaptics();
        WatchUi.requestUpdate();
    }

    function hapticIntervalForLevel(level as Number) as Number {
        if (level >= 5) {
            return 500;
        } else if (level == 4) {
            return 900;
        } else if (level == 3) {
            return 1500;
        } else if (level == 2) {
            return 2200;
        } else if (level == 1) {
            return 3200;
        }
        return 0;
    }

    function startHaptics() as Void {
        stopHaptics();
        _hapticIntervalMs = hapticIntervalForLevel(_lockedLevel);
        if (_hapticIntervalMs <= 0) {
            return;
        }
        _hapticTimer = new Timer.Timer();
        _hapticTimer.start(method(:onHapticTick), _hapticIntervalMs, true);
    }

    function stopHaptics() as Void {
        if (_hapticTimer != null) {
            _hapticTimer.stop();
            _hapticTimer = null;
        }
        _hapticIntervalMs = 0;
    }

    function onHapticTick() as Void {
        if (_lockedDevice == null) {
            stopHaptics();
            return;
        }
        _lockedLevel = stableBarLevel(_lockedFilteredRssi, _lockedLevel);
        var interval = hapticIntervalForLevel(_lockedLevel);
        if (interval <= 0) {
            stopHaptics();
            return;
        }
        if (interval != _hapticIntervalMs) {
            _hapticIntervalMs = interval;
            _hapticTimer.stop();
            _hapticTimer.start(method(:onHapticTick), interval, true);
        }
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(50, 100)]);
        }
    }

    function isScanning() as Boolean {
        return _scanning;
    }
}
