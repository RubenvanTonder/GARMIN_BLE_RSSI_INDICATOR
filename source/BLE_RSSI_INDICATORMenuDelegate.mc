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
        if (item == :item_increment) {
            view.increment();
        } else if (item == :item_decrement) {
            view.decrement();
        } else if (item == :item_reset) {
            view.reset();
        }
    }

}