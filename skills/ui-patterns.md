# UI Patterns Skill - Garmin Connect IQ WatchUi

## Overview
Common UI patterns for Monkey C WatchUi development on epix gen 2 (260x260 round display).

## View Hierarchy
```
Application.AppBase
  └── WatchUi.View (or WatchUi.GlideView for Glide)
        └── Custom View Classes
```

## Layout System (XML-based)

### Basic Layout (layout.xml)
```xml
<layout id="MainLayout">
    <!-- Text -->
    <label x="center" y="10" text="@Strings.title" 
           color="Graphics.COLOR_WHITE" 
           justification="Graphics.TEXT_JUSTIFY_CENTER" 
           font="Graphics.FONT_NUMBER_MEDIUM" />
    
    <!-- Bitmap -->
    <bitmap id="icon" x="center" y="50" filename="../drawables/icon.png" />
    
    <!-- Rectangle (for backgrounds, progress bars) -->
    <rectangle x="10" y="100" width="240" height="20" 
               color="Graphics.COLOR_BLUE" />
    
    <!-- Circle -->
    <circle x="center" y="center" radius="50" 
            color="Graphics.COLOR_RED" />
</layout>
```

### Dynamic Layout Updates
```monkeyc
function onUpdate(dc) {
    View.onUpdate(dc);
    // Custom drawing on top of layout
    dc.setColor(Graphics.COLOR_GREEN);
    dc.drawText(x, y, "RSSI: " + rssiValue, Graphics.TEXT_JUSTIFY_CENTER);
}
```

## View Lifecycle Methods
```monkeyc
function initialize() { View.initialize(); }

function onLayout(dc) { 
    setLayout(Rez.Layouts.MainLayout(dc)); 
}

function onShow() { 
    // Start timers, animations, sensors
    // Load heavy resources
}

function onUpdate(dc) { 
    View.onUpdate(dc);  // Always call parent first
    // Custom drawing here
}

function onHide() { 
    // Stop timers, free resources
    // Save state if needed
}
```

## Input Handling (BehaviorDelegate)

### Touch/Tap
```monkeyc
function onTap(event) {
    var x = event.getX();
    var y = event.getY();
    // Handle tap
    return true;  // Consumed
}
```

### Swipe/Gesture
```monkeyc
function onSwipe(event) {
    var direction = event.getSwipeDirection();
    // WatchUi.SWIPE_UP, DOWN, LEFT, RIGHT
}
```

### Button/Key Events
```monkeyc
function onKey(key) {
    if (key == WatchUi.KEY_UP) { ... }
    else if (key == WatchUi.KEY_DOWN) { ... }
    else if (key == WatchUi.KEY_ENTER) { ... }
    else if (key == WatchUi.KEY_BACK) { ... }
    return true;  // Consumed
}
```

## Menu System

### Menu Definition (menu.xml)
```xml
<menu id="MainMenu">
    <menu-item id="item_start" label="@Strings.start_scan" />
    <menu-item id="item_stop" label="@Strings.stop_scan" />
    <menu-item id="item_settings" label="@Strings.settings" />
</menu>
```

### Menu Delegate (MenuInputDelegate)
Pass the view instance into the delegate constructor (SDK sample pattern).
Do **not** use `WatchUi.getCurrentView()` inside `onMenuItem()` — while the
menu is showing, the current view is the menu itself, so an `instanceof`
check against your view always fails and the action never runs.

```monkeyc
class MyMenuDelegate extends WatchUi.MenuInputDelegate {
    private var _view as MyView;

    function initialize(view as MyView) {
        MenuInputDelegate.initialize();
        _view = view;
    }

    function onMenuItem(item as Symbol) as Void {
        if (item == :item_start) { _view.startScan(); }
        else if (item == :item_stop) { _view.stopScan(); }
    }
}
```

### Showing Menu
```monkeyc
function onMenu() as Boolean {
    WatchUi.pushView(new Rez.Menus.MainMenu(), new MyMenuDelegate(_view), WatchUi.SLIDE_UP);
    return true;
}
```

### App / Delegate Wiring (verified pattern)
Create the view first, pass it to the delegate — never resolve it later
via `getCurrentView()`:

```monkeyc
function getInitialView() as [Views] or [Views, InputDelegates] {
    var view = new MyView();
    var delegate = new MyDelegate(view);
    return [view, delegate];
}
```

### epix2 Button Map (from Devices/epix2/simulator.json)
| Physical | Behavior callback | Notes |
|----------|-------------------|-------|
| START (enter) | `onSelect()` | |
| UP tap | `onPreviousPage()` | |
| UP hold | `onMenu()` | Opens menu |
| DOWN | `onNextPage()` | |
| BACK (esc) | `onBack()` | Default: exit view |

Map actions to behaviors, not raw keys, for portability. Update on-screen
hints to match the actual mapping.

## Navigation Between Views

### Push View (with delegate)
```monkeyc
WatchUi.pushView(new DetailView(), new DetailDelegate(), WatchUi.SLIDE_IMMEDIATE);
```

### Pop View
```monkeyc
WatchUi.popView();  // Returns to previous view
```

### Replace View
```monkeyc
WatchUi.replaceView(new NewView(), new NewDelegate());
```

## Graphics Drawing (Dc - Draw Context)

### Colors
```monkeyc
dc.setColor(Graphics.COLOR_WHITE);
dc.setColor(Graphics.COLOR_BLACK);
dc.setColor(Graphics.COLOR_RED);
// Or custom: dc.setColor(0xFF0000);
```

### Text
```monkeyc
dc.setFont(Graphics.FONT_NUMBER_MEDIUM);
dc.drawText(x, y, "Text", Graphics.TEXT_JUSTIFY_CENTER);
```

### Shapes
```monkeyc
dc.drawRect(x, y, width, height, color);
dc.fillRect(x, y, width, height, color);
dc.drawCircle(x, y, radius, color);
dc.fillCircle(x, y, radius, color);
dc.drawLine(x1, y1, x2, y2, color);
```

### Images
```monkeyc
var bitmap = Rez.Drawables.MyImage();
dc.drawBitmap(x, y, bitmap);
```

## Animations

### Timer-based Animation (verified SDK 9.3.1)
`Toybox.Timer.Timer` is an instantiable class — there are **no** static
`Timer.startTimer()` / `Timer.stopTimer()` methods. Correct pattern:

```monkeyc
import Toybox.Timer;

var animTimer = null;

function onShow() {
    animTimer = new Timer.Timer();
    animTimer.start(method(:onAnimTick), 100, true);
}

function onAnimTick() as Void {
    WatchUi.requestUpdate();
}

function onHide() {
    if (animTimer != null) {
        animTimer.stop();
        animTimer = null;
    }
}
```

Signature: `start(callback, timeMs, repeat)`. Stop with instance `stop()`.
To pause on hide but resume on show, stop the timer without clearing the
"active" flag; restart in `onShow()`.

### Haptics (Attention)
```monkeyc
import Toybox.Attention;

function vibrateOnce() as Void {
    if (Attention has :vibrate) {
        var vibeData = [
            new Attention.VibeProfile(50, 200)  // 50% duty, 200 ms
        ];
        Attention.vibrate(vibeData);
    }
}
```
`VibeProfile(dutyCyclePercent, lengthMs)`. Simulator has no motor — verify
haptics on device only. Avoid calling `vibrate()` during `onShow()` before
first draw; trigger from button handlers or timer callbacks instead.

### Locked-Device RSSI Haptics (verified build 2026-12-15, device feel unverified)
While locked onto a BLE device, pulse faster as the signal strengthens —
the wearer can hunt for the strongest spot by feel, eyes off the watch.
Implementation in `BLE_RSSI_INDICATORView` (`startHaptics()` /
`onHapticTick()` / `hapticIntervalForLevel()`):

- A repeating `Timer.Timer` is started in `lockOnCurrent()` and stopped in
  `unlock()`, `clearDevices()`, and `onHide()`. It never runs unlocked.
- Each tick re-checks `_lockedDevice != null` (self-stops if unlocked),
  recomputes the stable level via `stableBarLevel(_lockedFilteredRssi,
  _lockedLevel)` (hysteresis — see Signal Strength Visualization), and
  restarts the timer with the new interval when the level changed
  (`stop()` + `start()` on the same instance). Level 0 stops the timer.
- Pulse: `Attention.vibrate([new Attention.VibeProfile(50, 100)])`,
  guarded by `Attention has :vibrate`.
- Interval mapping (user-chosen "slower" set): level 5 (>= -62 dBm) 500 ms,
  4 (>= -67) 900 ms, 3 (>= -72) 1500 ms, 2 (>= -80) 2200 ms, 1 (>= -90)
  3200 ms, 0 none. Stronger signal = quicker succession, per requirement.
- Simulator has no motor: the timer/vibrate calls execute harmlessly in
  the sim, but pulse feel and cadence are physical-epix2-only verification.

### Easing Functions
```monkeyc
// Simple linear interpolation
var progress = (currentTime - startTime) / duration;
progress = Math.min(1.0, Math.max(0.0, progress));
// Apply easing: progress = progress * progress (ease-in)
```

## epix gen 2 Specifics (260x260 Round)

### Screen Coordinates
- Center: (130, 130)
- Safe area: Avoid edges (bezel)
- Recommended content area: ~220x220 centered

### Font Sizes
- `FONT_TINY` - Very small
- `FONT_SMALL` - Small labels
- `FONT_MEDIUM` - Body text
- `FONT_LARGE` - Headers
- `FONT_NUMBER_MEDIUM` - Numbers
- `FONT_NUMBER_LARGE` - Large numbers

### Color Considerations
- Always-on display: Use high contrast
- Ambient mode: Simplified UI, fewer updates
- Test in bright sunlight and dark conditions

## Common UI Patterns for RSSI Indicator

### Signal Strength Visualization (verified on epix2)
Never display raw RSSI — it jitters ±10 dBm between advertisements.
Filter per device with an exponential moving average, then map to bars:

```monkeyc
// Median-of-5 filter (replaced the 2-sample EMA on 2026-12-15).
// Keep the last 5 raw samples per device; the median rejects
// single-sample spikes that a mean/EMA absorbs. Window mutates in
// place (oldest dropped once full); returns the raw sample while
// the window is still filling (median of 1..4 samples).
function pushSample(window as Array<Number>, raw as Number) as Number {
    window.add(raw);
    while (window.size() > 5) { window.remove(window[0]); }
    return medianOf(window);
}

function medianOf(window as Array<Number>) as Number {
    var sorted = window.slice(0, window.size());  // slice REQUIRES (start, end)
    var n = sorted.size();
    for (var i = 0; i < n; i++) {
        for (var j = i + 1; j < n; j++) {
            if (sorted[j] < sorted[i]) {
                var tmp = sorted[i]; sorted[i] = sorted[j]; sorted[j] = tmp;
            }
        }
    }
    if (n % 2 == 1) { return sorted[n / 2]; }
    return (sorted[n / 2 - 1] + sorted[n / 2]) / 2;
}

// 5-bar level from filtered RSSI. dB is logarithmic (10 dB = 10x power),
// so equal dB steps compress the strong end. Thresholds are non-linear:
// gaps widen toward the weak end (10/8/5/5 dB) for resolution where
// peak-hunting happens. Rising thresholds (dBm) for levels 1..5:
// -90, -80, -72, -67, -62.
function barLevel(filtered as Number) as Number {
    if (filtered >= -62) { return 5; }
    else if (filtered >= -67) { return 4; }
    else if (filtered >= -72) { return 3; }
    else if (filtered >= -80) { return 2; }
    else if (filtered >= -90) { return 1; }
    return 0;
}

function risingThreshold(level as Number) as Number {
    if (level >= 5) { return -62; }
    else if (level == 4) { return -67; }
    else if (level == 3) { return -72; }
    else if (level == 2) { return -80; }
    else if (level == 1) { return -90; }
    return 0;
}

// Hysteresis (3 dB fall band): rise immediately at the threshold, fall
// only after dropping 3 dB below it. Prevents bar/cadence flutter when
// filtered RSSI hovers at a threshold. Stateful — pass the previous
// level; seed with barLevel() on lock, reset to 0 on unlock/clear.
function stableBarLevel(filtered as Number, previous as Number) as Number {
    var HYSTERESIS_DB = 3;
    var level = previous;
    while (level < 5 && filtered >= risingThreshold(level + 1)) { level++; }
    while (level > 0 && filtered < risingThreshold(level) - HYSTERESIS_DB) { level--; }
    return level;
}

// Per-bar color: red -> orange -> yellow -> green (lit), dark gray (unlit)
function barColor(level as Number) as Number {
    if (level == 1) { return Graphics.COLOR_RED; }
    else if (level == 2) { return Graphics.COLOR_ORANGE; }
    else if (level == 3) { return Graphics.COLOR_YELLOW; }
    else if (level >= 4) { return Graphics.COLOR_GREEN; }
    return Graphics.COLOR_DK_GRAY;
}
```
Store one filtered value per device (parallel array to the `ScanResult`
list) plus one sample window per device (`_sampleWindows`, parallel to
`_devices`); seed the locked window by copying the browsed device's
window on lock (`_lockedWindow`), so filtering continues seamlessly.
See `drawBars()` / `pushSample()` / `medianOf()` in
`BLE_RSSI_INDICATORView`. Note: Monkey C `Array.slice(start, end)`
requires both arguments — a zero-argument copy call fails to compile.

Hysteresis state: `_displayLevel` (browsing) and `_lockedLevel` (locked)
are separate — `drawBars(..., locked)` updates the matching one, and the
haptic tick updates `_lockedLevel` so bars and cadence share one stable
level. Seed `_lockedLevel = barLevel(_lockedFilteredRssi)` in
`lockOnCurrent()`; reset both to 0 on unlock/clear. Verified build
2026-12-15; threshold-flutter behaviour is device-only verification
(simulator BLE is mock).

### 3-Device Sliding List + Edge Button Icons (2026-12-15)
Browsing shows a sliding window of 3 rows (name + dBm + mini bars each);
the selected row (`_index`) is shown in white text (others gray — no
background bar; the earlier dark-green fill was removed 2026-12-15) and
the window slides by one when the selection reaches an edge, swapping in
the next device. `drawDeviceList()` computes `start = clamp(_index - 1,
0, count - 3)`; rows start at 34% height, 15% apart. Mini bars
(`drawMiniBars()`) use the pure `barLevel()` mapping (no hysteresis
state) at 7px wide bars. Locked view is unchanged (single device, large
bars via `drawBars()` with hysteresis).

Button affordances are drawn at the physical edges with `Dc` primitives
(`drawButtonIcons()`), replacing the old bottom hint-text lines:
- START state icon (top-right status indicator, x=82%, y=18% — moved
  from right-middle 2026-12-15, no longer adjacent to the physical
  START button): green play triangle when stopped, red closed lock
  (body + full arc shackle) when scanning, orange **key** glyph (ring
  bow + diagonal shaft + teeth, `drawUnlockIcon()`) when locked — a
  partial-arc padlock did not read as "unlocked" at 16px.
- UP (left-upper, x=10%, y=34%): up triangle. DOWN (left-lower, y=66%):
  down triangle. **Both arrows are hidden while locked** (browsing is
  disabled then; guard on `_lockedDevice == null`).
- Locked name at 30% height, locked dBm (`FONT_LARGE`) at 44%; browse
  dBm is `FONT_SMALL`.

**Monkey C coordinate rule (hit 2026-12-15):** `Dc` drawing methods take
integer `Number` coordinates. Float expressions like `width * 0.14` fail
to compile ("Invalid '$.Toybox.Lang.Float' passed as parameter of type
'$.Toybox.Lang.Number'"). Use integer math: `(width * 14) / 100`.

### Status Indicators
```monkeyc
// Scanning animation
var dots = ".".repeat((Time.now() / 500) % 4);
dc.drawText(centerX, y, "Scanning" + dots, Graphics.TEXT_JUSTIFY_CENTER);

// Connected device info
dc.drawText(centerX, y, deviceName, Graphics.TEXT_JUSTIFY_CENTER);
dc.drawText(centerX, y+20, "RSSI: " + rssi + " dBm", Graphics.TEXT_JUSTIFY_CENTER);
```

## Best Practices
1. **Call parent methods** - `View.onUpdate(dc)`, `BehaviorDelegate.initialize()`
2. **Request updates efficiently** - `requestUpdate()` not continuous timers
3. **Free resources in onHide** - Bitmaps, timers, sensors
4. **Handle ambient mode** - Simplify UI, reduce update frequency
5. **Test on round screen** - Content near edges may be clipped