# DesktopAquarium

A native macOS desktop aquarium with animated pixel fish, shared multi-monitor coordinates, and click-through transparent windows.

## Run

Requires macOS 13+ and Xcode 15+ (no third-party dependencies).

```sh
git clone https://github.com/geeick/DesktopAquarium.git
cd DesktopAquarium
open Package.swift
```

Select the DesktopAquarium scheme and My Mac, then press Command-R. Alternatively run `swift run` from Terminal. Use the fish menu bar icon to add, remove, pause or reset fish, or quit.

Use extended displays (not mirroring) in System Settings > Displays. Fish cross shared display edges; disconnected displays are handled automatically. Desktop layering can vary with macOS versions and Spaces. This is an untested starter, not a signed distributable app.
