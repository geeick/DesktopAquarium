# DesktopAquarium

A tiny living pixel-art ecosystem for macOS 13+. AppKit-only rendering with small transparent click-through windows, 24 Hz movement, and a maximum of 16 creatures. No SpriteKit or third-party dependencies.

## Build a standalone app

With Xcode or its command-line tools installed:

```sh
git pull origin main
bash scripts/build-app.sh
open dist/DesktopAquarium.app
```

Copy the app from dist to Applications if desired. Quit Xcode and the old aquarium first. The app is locally ad-hoc signed, not notarized. No Xcode or Terminal is required after building. Alternatively use swift run.

## Swimming speed

Choose **Swimming Speed** in the fish menu to select 0.5×–4× in 0.5 increments. The default is 2× and your choice persists. Awake creatures maintain a minimum cruising speed and turn smoothly; night rest remains intentionally slower (disable Sleep at Night for normal swimming after 11 PM). The multiplier changes travel speed, not egg, rare-creature or feeding timers.

## Feeding mode

Press **Option+F** to enter or exit feeding mode (or use the fish menu). Click to feed and double-click to scatter. Press Escape to exit. While active, lightly tinted nonactivating panels consume clicks across each display's usable area, including over open apps; reveal the desktop first for the best experience. The menu bar and normally reserved Dock area are not covered. Mode exits after two minutes without feeding clicks or when displays change. No permanent mouse event monitor is used. If a shortcut cannot be registered, the fish menu remains available.

## Ecosystem

- Five common species and two rare species; rare visitors arrive after 90 seconds of unpaused simulation, then every 2–5 minutes.
- Personalities influence cursor attraction, shyness, and swim speed. Social creatures form friendships and tend to follow each other.
- Feeding mode consumes clicks while active; ordinary mouse clicks work normally outside the mode. The first click of a double-click can also feed. Menu Feed and Scatter actions remain available.
- Food gives growth; three meals and a friend allow an egg, subject to cooldown and population cap. Eggs hatch after 45 seconds of unpaused simulation. Young fish gradually grow.
- Night rest from 11 PM to 7 AM, optional Dock-area gathering, and optional wallpaper contrast adaptation. Wallpaper average brightness is sampled on image URL changes, at most once per minute; dynamic wallpapers may not expose usable images. Gathering targets the bottom of the main visible display, not an exact side-Dock location.
- Species collection persists in UserDefaults. Individual creatures, friendships, and eggs reset when the app quits.
- Display changes are detected. Fish cross adjacent screen edges in the global coordinate system. macOS may clip a small window at a display seam or hide desktop-level windows in some Spaces.

## Testing

This version has not yet been compiled or profiled on macOS. Build locally, check Activity Monitor for DesktopAquarium and WindowServer, and verify display transitions and mouse click behavior. No measured memory or CPU claim is made.
