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
```monkeyc
function onMenuItem(item) {
    if (item == :item_start) { startScan(); }
    else if (item == :item_stop) { stopScan(); }
    else if (item == :item_settings) { pushSettingsView(); }
}
```

### Showing Menu
```monkeyc
function onMenu() {
    WatchUi.pushView(Rez.Menus.MainMenu(), new MenuDelegate(), WatchUi.SLIDE_UP);
    return true;
}
```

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

### Timer-based Animation
```monkeyc
var animTimer = null;

function onShow() {
    animTimer = Timer.startTimer(100, true, method() {
        // Update animation state
        requestUpdate();  // Triggers onUpdate
    });
}

function onHide() {
    if (animTimer) { Timer.stopTimer(animTimer); }
}
```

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

### Signal Strength Visualization
```monkeyc
// Bar indicator
var bars = Math.max(0, Math.min(4, (rssi + 100) / 10));  // -100 to -60 dBm
for (i = 0; i < 4; i++) {
    var color = (i < bars) ? Graphics.COLOR_GREEN : Graphics.COLOR_DARK_GRAY;
    dc.fillRect(x + i*20, y, 15, 10 + i*5, color);
}

// Circle indicator
var radius = Math.max(10, Math.min(50, (rssi + 100) * 1.5));
dc.drawCircle(centerX, centerY, radius, Graphics.COLOR_BLUE);
```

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