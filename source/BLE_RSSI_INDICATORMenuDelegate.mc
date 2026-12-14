import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class BLE_RSSI_INDICATORMenuDelegate extends WatchUi.MenuInputDelegate {

    function initialize() {
        MenuInputDelegate.initialize();
    }

    function onMenuItem(item as Symbol) as Void {
        var view = WatchUi.getCurrentView();
        if (view instanceof BLE_RSSI_INDICATORView) {
            if (item == :item_start_vibe) {
                view.startVibrationTimer();
            } else if (item == :item_stop_vibe) {
                view.stopVibrationTimer();
            }
        }
    }

}