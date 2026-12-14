import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.System;
import Toybox.Timer;
import Toybox.Attention;

class BLE_RSSI_INDICATORView extends WatchUi.View {

    var vibeTimer = null;
    var isVibrating = false;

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
        // Restore vibration state if it was active
        if (isVibrating) {
            startVibrationTimer();
        }
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        // Call the parent onUpdate function to redraw the layout
        View.onUpdate(dc);
    }

    // Called when this View is removed from the screen. Save the
    // state of this View here. This includes freeing resources from
    // memory.
    function onHide() as Void {
        // Pause the timer but preserve isVibrating so onShow() can resume it.
        if (vibeTimer != null) {
            vibeTimer.stop();
            vibeTimer = null;
        }
    }

    function startVibrationTimer() as Void {
        if (vibeTimer != null) {
            return; // Already running
        }
        isVibrating = true;
        // Vibrate immediately on start
        vibrateOnce();
        // Then vibrate every 5 seconds
        vibeTimer = new Timer.Timer();
        vibeTimer.start(method(:vibeCallback), 5000, true);
    }

    function vibeCallback() as Void {
        vibrateOnce();
    }

    function vibrateOnce() as Void {
        if (Attention has :vibrate) {
            var vibeData = [
                new Attention.VibeProfile(100, 200)  // 100% duty cycle for 200 ms
            ];
            Attention.vibrate(vibeData);
        }
    }

    function stopVibrationTimer() as Void {
        if (vibeTimer != null) {
            vibeTimer.stop();
            vibeTimer = null;
        }
        isVibrating = false;
    }

    function toggleVibration() as Void {
        if (isVibrating) {
            stopVibrationTimer();
        } else {
            startVibrationTimer();
        }
    }

    function getVibrationState() as Boolean {
        return isVibrating;
    }
}
