import Toybox.Lang;
import Toybox.WatchUi;

class BLE_RSSI_INDICATORDelegate extends WatchUi.BehaviorDelegate {

    private var _view as BLE_RSSI_INDICATORView;

    function initialize(view as BLE_RSSI_INDICATORView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onMenu() as Boolean {
        WatchUi.pushView(new Rez.Menus.MainMenu(), new BLE_RSSI_INDICATORMenuDelegate(_view), WatchUi.SLIDE_UP);
        return true;
    }

    function onSelect() as Boolean {
        _view.increment();
        return true;
    }

    function onNextPage() as Boolean {
        _view.decrement();
        return true;
    }

}