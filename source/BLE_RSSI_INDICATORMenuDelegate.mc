import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class BLE_RSSI_INDICATORMenuDelegate extends WatchUi.MenuInputDelegate {

    var view;

    function initialize(view as BLE_RSSI_INDICATORView) {
        MenuInputDelegate.initialize();
        self.view = view;
    }

    function onMenuItem(item as Symbol) as Void {
        if (item == :item_start_scan) {
            view.startScan();
        } else if (item == :item_stop_scan) {
            view.stopScan();
        } else if (item == :item_lock) {
            view.lockOnCurrent();
        } else if (item == :item_unlock) {
            view.unlock();
        } else if (item == :item_clear) {
            view.clearDevices();
        }
    }

}