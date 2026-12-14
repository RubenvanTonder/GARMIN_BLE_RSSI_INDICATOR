import Toybox.BluetoothLowEnergy;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class BLE_RSSI_INDICATORView extends WatchUi.View {

    private var _devices as Array<BluetoothLowEnergy.ScanResult>;
    private var _index as Number;
    private var _scanning as Boolean;

    function initialize() {
        View.initialize();
        _devices = [];
        _index = 0;
        _scanning = false;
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
        var width = dc.getWidth();
        var height = dc.getHeight();

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var header = _scanning ? "Scanning..." : "Stopped";
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * 0.18, Graphics.FONT_MEDIUM,
            header + "  " + _devices.size(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        if (_devices.size() == 0) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(width / 2, height * 0.42, Graphics.FONT_SMALL,
                "No devices yet",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            var device = _devices[_index];
            var name = device.getDeviceName();
            if (name == null) {
                name = "(unnamed)";
            }
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(width / 2, height * 0.38, Graphics.FONT_SMALL,
                name,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(width / 2, height * 0.52, Graphics.FONT_MEDIUM,
                device.getRssi() + " dBm",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(width / 2, height * 0.64, Graphics.FONT_XTINY,
                (_index + 1) + " / " + _devices.size(),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * 0.78, Graphics.FONT_XTINY,
            "START: Scan  UP/DOWN: Browse",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(width / 2, height * 0.88, Graphics.FONT_XTINY,
            "UP-hold: Menu",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function onHide() as Void {
    }

    function addScanResult(result as BluetoothLowEnergy.ScanResult) as Void {
        for (var i = 0; i < _devices.size(); i++) {
            if (result.isSameDevice(_devices[i])) {
                _devices[i] = result;
                WatchUi.requestUpdate();
                return;
            }
        }
        _devices.add(result);
        WatchUi.requestUpdate();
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
        _index = 0;
        WatchUi.requestUpdate();
    }

    function isScanning() as Boolean {
        return _scanning;
    }
}
