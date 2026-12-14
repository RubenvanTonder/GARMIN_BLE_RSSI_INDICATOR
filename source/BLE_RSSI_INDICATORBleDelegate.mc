import Toybox.BluetoothLowEnergy;
import Toybox.Lang;

class BLE_RSSI_INDICATORBleDelegate extends BluetoothLowEnergy.BleDelegate {

    private var _view as BLE_RSSI_INDICATORView;

    function initialize(view as BLE_RSSI_INDICATORView) {
        BleDelegate.initialize();
        _view = view;
    }

    function onScanResults(scanResults as Iterator) as Void {
        for (var result = scanResults.next(); result != null; result = scanResults.next()) {
            if (result instanceof BluetoothLowEnergy.ScanResult) {
                _view.addScanResult(result);
            }
        }
    }
}
