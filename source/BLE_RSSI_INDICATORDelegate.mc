import Toybox.Lang;
import Toybox.WatchUi;

class BLE_RSSI_INDICATORDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onMenu() as Boolean {
        WatchUi.pushView(new Rez.Menus.MainMenu(), new BLE_RSSI_INDICATORMenuDelegate(), WatchUi.SLIDE_UP);
        return true;
    }

}