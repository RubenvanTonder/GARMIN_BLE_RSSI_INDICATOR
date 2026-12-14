import Toybox.Application;
import Toybox.BluetoothLowEnergy;
import Toybox.Lang;
import Toybox.WatchUi;

class BLE_RSSI_INDICATORApp extends Application.AppBase {

    private var _view as BLE_RSSI_INDICATORView?;
    private var _bleDelegate as BLE_RSSI_INDICATORBleDelegate?;

    function initialize() {
        AppBase.initialize();
        _view = new BLE_RSSI_INDICATORView();
    }

    // onStart() is called on application start up
    function onStart(state as Dictionary?) as Void {
        _bleDelegate = new BLE_RSSI_INDICATORBleDelegate(_view);
        BluetoothLowEnergy.setDelegate(_bleDelegate);
    }

    // onStop() is called when your application is exiting
    function onStop(state as Dictionary?) as Void {
    }

    // Return the initial view of your application here
    function getInitialView() as [Views] or [Views, InputDelegates] {
        var delegate = new BLE_RSSI_INDICATORDelegate(_view);
        return [_view, delegate];
    }

}

function getApp() as BLE_RSSI_INDICATORApp {
    return Application.getApp() as BLE_RSSI_INDICATORApp;
}