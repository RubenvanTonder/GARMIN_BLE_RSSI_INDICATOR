import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Attention;

class BLE_RSSI_INDICATORView extends WatchUi.View {

    var count = 0;
    var lastAction = "Ready";

    function initialize() {
        View.initialize();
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

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * 0.30, Graphics.FONT_LARGE,
            "Count: " + count,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, height * 0.52, Graphics.FONT_SMALL,
            lastAction,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.drawText(width / 2, height * 0.72, Graphics.FONT_XTINY,
            "START: +1  DOWN: -1",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.drawText(width / 2, height * 0.82, Graphics.FONT_XTINY,
            "UP-hold: Menu  BACK: Back",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function onHide() as Void {
    }

    function increment() as Void {
        count++;
        lastAction = "Incremented";
        vibrateOnce();
        WatchUi.requestUpdate();
    }

    function decrement() as Void {
        count--;
        lastAction = "Decremented";
        vibrateOnce();
        WatchUi.requestUpdate();
    }

    function vibrateOnce() as Void {
        if (Attention has :vibrate) {
            var vibeData = [
                new Attention.VibeProfile(50, 200)
            ];
            Attention.vibrate(vibeData);
        }
    }   

    function reset() as Void {
        count = 0;
        lastAction = "Reset";
        WatchUi.requestUpdate();
    }

    function getCount() as Number {
        return count;
    }
}
