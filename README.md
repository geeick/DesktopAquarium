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

- Thirteen species including angelfish, betta, seahorse, crabs, snails and lanternfish. Random events start after 90 seconds, then every 5–15 minutes of unpaused simulation: rare visitors, color changes, mystery eggs or surprise food. Population capped at 16.
- Personalities influence cursor attraction, shyness, and swim speed. Social creatures form friendships and tend to follow each other.
- Feeding mode consumes clicks while active; ordinary mouse clicks work normally outside the mode. The first click of a double-click can also feed. Menu Feed and Scatter actions remain available.
- Food gives growth; three meals and a friend allow an egg, subject to cooldown and population cap. Eggs hatch after 45 seconds of unpaused simulation. Young fish gradually grow.
- Night rest from 11 PM to 7 AM, optional Dock-area gathering, and optional wallpaper contrast adaptation. Wallpaper average brightness is sampled on image URL changes, at most once per minute; dynamic wallpapers may not expose usable images. Gathering targets the bottom of the main visible display, not an exact side-Dock location.
- Individuals, UUIDs, names, colors, parents, friendships, size, eggs, plants and recent events persist in a versioned Codable snapshot in UserDefaults, saved every 30 seconds of active simulation and on normal quit. Simulation timers pause while the app is closed; plant growth uses real time. Older versions only saved species discoveries, so existing live individuals from 2.2 cannot be recovered.
- Display changes are detected. Fish cross adjacent screen edges in the global coordinate system. macOS may clip a small window at a display seam or hide desktop-level windows in some Spaces.

## Habitat and encyclopedia

Open the fish menu > Habitat to add crabs, snails or seaweed. Crabs and snails move along the display floor; plants grow one stage every six hours up to stage five, including while the app is closed. Plant count is capped at sixteen. Same-species schooling is optional. Jellyfish, moonfish and lanternfish are nocturnal and remain awake at night when Sleep at Night is enabled. Pufferfish inflate when startled; other species have individualized pixel animation rates. Eggs inherit a simplified color gene and personality, with a 5% mutation probability; same-species friends may contribute genes, otherwise the laying creature alone does. This is a game mechanic, not a biological model.

Open Encyclopedia for a visual species grid, individual names, traits and recent events. The window shows a snapshot when opened. The menu collection remains live.

For projector habitat, connect a projector as an extended macOS display (not mirrored), choose it by name under Habitat > Projector Display, then choose Send Fish to Projector to move swimming creatures there immediately. Explorer creatures also periodically steer toward the chosen display. The projector uses existing desktop-level windows and its own wallpaper; this is not projection mapping or geometric calibration. Display identity uses macOS display IDs and may need reselection after reconnecting hardware.

## Visual update 3.1

Smaller, more detailed pixel sprites, distinct silhouettes, and optional cached bioluminescence. Appearance offers creature size and glow controls. Add Specific Species allows common fish selection. Existing saved individuals retain their identity and growth; scaling is visual only.

Habitat > Spread Plants adds up to four new plants, distributing them across displays and different positions. Existing plants are retained. Plants grow taller over 24 hours, with four palettes and optional glowing tips. Natural Plant Spread adds another plant after six hours since the last planting, up to 16. Plants Over Dock enables literal overlap for bottom-rooted plants; these windows remain click-through but can visually cover other windows in their small area. Disable this if distracting. Higher plants remain at desktop level.

The artwork is procedural, not the full-screen concept image. No background video or full-screen effects are needed. The shared sprite cache is bounded to 96 images.

## Testing

This version has not yet been compiled or profiled on macOS. Build locally, check Activity Monitor for DesktopAquarium and WindowServer, and verify display transitions and mouse click behavior. No measured memory or CPU claim is made.

## Manual planting and Dock overlay
Choose Habitat > Plant Yourself and select a plant type. Click on the desired display to plant at that horizontal position, rooted at the bottom; Escape exits. Existing locations are saved and no longer rearranged on launch or automatic planting. Explicit Redistribute Plants still rearranges them. In Feeding Mode, click near a growing plant to add two hours of growth to the nearest immature plant, as well as feeding fish. Plants grow a stage every six hours of real time (including offline), reaching maturity after 24 hours or up to 12 fertilizer clicks. Planting uses the same temporary click-blocking overlay as feeding. Maximum 16 plants. Plant geometry snaps to the default adult fish's two-point grid; baby and size-adjusted fish may use different pixel sizes. Plants Over Dock places plant windows above the Dock while remaining click-through; they can also visually overlap normal windows in their area. Turn it off for desktop-only plants.

## Aquarium manager
Manage Aquarium provides species counts and a batch population editor (16 total, including eggs). Applying retains existing individuals of matching species and turns off natural population changes. Re-enable breeding and events if desired. Plants now root just above the bottom Dock area, not over the icons. Plant growth uses saved accumulated age, with default 60x (24 minutes to maturity), selectable pause/1x/12x/60x/360x, plus per-plant feeding, grow, shrink and removal controls. Growth continues offline at the selected rate. Plants redraw on small growth increments, checked every five seconds during active simulation. The former Dock overlap setting is no longer exposed.

## Depth and quick planting
Option+P enters planting directly; Option+F opens feeding with a clickable mode toolbar. While the overlay is active, 1–5 switch between feed, kelp, glowing seaweed, purple coral and pink coral. Escape exits. Depth uses stable individual IDs to assign approximate 30/50/20 percent background/middle/foreground layers. Background fish scale 0.8x and fade slightly; foreground fish scale only 1.12x. Window levels interleave vegetation and fish below desktop icons. Plants remain rooted above the Dock. Appearance toggles depth and sparse bubbles/particles (maximum 12, updated at 10 Hz). Existing sprite art and saved state remain unchanged. Depth layers are stable, not animated transitions. macOS window ordering and rendering need local testing.

## Living habitat
Depth now varies continuously with individual phases; fish scale 0.92–1.06x, with depth-dependent currents and small cursor-driven horizontal parallax. Shy fish periodically seek mature plants and move behind vegetation. Jellyfish drift and pulse vertically when not feeding or startled. Existing plant anchors remain fixed; growth shapes vary, plant tips sway on a two-point grid, and up to three small rock/shell clusters per display appear beside existing plants. One temporary distant school of five silhouettes occasionally travels across a display; it is not part of the saved population. Lighting is localized to smaller existing creature halos and terrain highlights rather than full-screen light rays. Living Habitat Effects can be disabled in Settings > Appearance. Habitat animation is limited to four updates per second; existing particles retain their cap. No new dependencies or full-screen rendering surfaces. Local macOS build and profiling required.

## Strong parallax
Settings > Appearance > Parallax Strength: Off, Gentle, Strong (default), Extra Strong. A smoothed two-axis virtual camera moves nearer fish up to 100 horizontal and 54 vertical points at Strong, with far fish moving much less. Vegetation and its associated rocks shift horizontally while roots stay above the Dock. Saved planting positions do not change; camera offsets are disabled during interaction mode for accurate planting and feeding. Depth contrast and relative travel speeds are stronger, but foreground scaling is capped at 1.10x. No additional rendering windows. This remains a simulated cursor-driven effect, not tracked head movement or a physical 3D camera.

## Depth emphasis
Cursor parallax is reduced to 22 horizontal / 10 vertical points at Strong (Gentle is the fresh-install default). Existing strength settings are retained but use the reduced offsets. Fish depth now varies continuously between approximately 52–105% size and 32–100% opacity, with more faded background vegetation. Foreground fish remain close to normal size. Sprite artwork and saved aquarium state are unchanged.
