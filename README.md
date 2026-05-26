# kde-show-desk-animation

macOS-style **Show Desktop** for KDE Plasma 6 — left-click the empty desktop area and your windows fly off to the nearest screen edge. Click again, they fly back.

Two small pieces:

1. **Containment-action plugin** (C++) — adds a "Show Desktop on Click" action that Plasma can bind to a mouse button on the desktop background.
2. **KWin effect** (JavaScript) — replaces the default *Eye on Screen* (suck-to-center) animation with a *scatter-to-edges* animation.

Both install **user-locally** — no system files touched outside `~/.local` and `~/.config`. No persistent daemon.

---

## Demo

> *Add a screen recording here (e.g., `docs/demo.gif`) and embed:*
> `![demo](docs/demo.gif)`

---

## Requirements

- **KDE Plasma 6** (tested on 6.6.5). May work on 6.5+, untested.
- Wayland or X11 session.
- A C++17 compiler, CMake, and KDE Frameworks 6 / Plasma 6 development headers.

### Install build dependencies

| Distro | Command |
|---|---|
| Arch / Manjaro / EndeavourOS | `sudo pacman -S --needed extra-cmake-modules kcoreaddons kconfig ki18n plasma-activities cmake qt6-base gcc` |
| Debian / Ubuntu / KDE neon | `sudo apt install extra-cmake-modules libkf6coreaddons-dev libkf6config-dev libkf6i18n-dev libplasma-dev cmake qt6-base-dev g++` |
| Fedora / RHEL | `sudo dnf install extra-cmake-modules kf6-kcoreaddons-devel kf6-kconfig-devel kf6-ki18n-devel plasma6-libplasma-devel cmake qt6-qtbase-devel gcc-c++` |
| openSUSE | `sudo zypper install extra-cmake-modules kf6-kcoreaddons-devel kf6-kconfig-devel kf6-ki18n-devel libplasma6-devel cmake qt6-base-devel gcc-c++` |

The installer detects your distro and prints the right command if a dep is missing.

---

## Install

```bash
git clone https://github.com/Tolib-N8/kde-show-desk-animation.git
cd kde-show-desk-animation
./install.sh
```

That's it. After it finishes:

- Left-click on empty desktop area → windows scatter to nearest screen edges.
- Left-click again → windows return.
- Right-click context menu still works as before.

If left-click does nothing immediately after install, **log out and back in once** — the session env hook needs to be loaded by Plasma's startup.

---

## Uninstall

```bash
./uninstall.sh
```

Removes the plugin, effect, mouse binding, env hook, and restores Plasma's default left-click behavior (no action).

---

## Configuration

### Change the mouse button or modifier

Edit `~/.config/plasma-org.kde.plasma.desktop-appletsrc`. Look for `[ActionPlugins][N]` sections and change `LeftButton;NoModifier` to one of:

- `MiddleButton;NoModifier` — middle-click
- `LeftButton;ShiftModifier` — Shift+Left-click
- `LeftButton;MetaModifier` — Super+Left-click

After editing, run `qdbus6 org.kde.KWin /KWin reconfigure` and either log out or restart `plasmashell`.

### Change animation duration

Edit `~/.local/share/kwin/effects/kde-show-desk-animation/contents/code/main.js` and change `animationTime(280)` (default 280 ms). Then:

```bash
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect kde-show-desk-animation
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect kde-show-desk-animation
```

### Change off-screen direction

In the same `main.js`, the `edgeTarget()` function picks the nearest edge for each window. You can hard-code it to always fly down (mac-classic) by replacing the function body with:
```js
var g = w.screen.geometry;
return { value1: w.x, value2: g.y + g.height + 60 };
```

---

## How it works

### The trigger (C++ containment action)

Plasma 6 ships only six containment-action plugins — none of them invokes `showDesktop` or runs arbitrary commands. So the trigger half is a tiny C++ plugin against `Plasma::ContainmentActions` that returns exactly one `QAction` from `contextualActions()`. When the action list has length 1, Plasma fires it directly on button press instead of showing a menu. The action toggles `org.kde.KWin.showingDesktop` via D-Bus.

### The animation (KWin JavaScript effect)

Plasma 6.6 removed the historical `windowaperture` effect (the closest macOS-like option in older KDE). The only remaining built-in show-desktop animation is `eyeonscreen`, which sucks windows to the center of the screen — not the macOS look.

The effect here uses the same KWin Effects JavaScript API as `eyeonscreen` (`effects.showingDesktopChanged`, `animate()`, `Effect.Position`, `Effect.Opacity`, `QEasingCurve.InCubic`/`OutCubic`). For each visible window it picks the nearest screen edge and animates Position + Opacity. The wallpaper and docks are explicitly left untouched (animating them caused background flicker).

Marked with `X-KWin-Exclusive-Category: show-desktop`, so it cleanly replaces `eyeonscreen` in Plasma's "Show Desktop Animation" effect group.

---

## Troubleshooting

- **`loadedEffects` D-Bus property returns garbage in Plasma 6.6** — known issue. Use `qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded kde-show-desk-animation` to check a specific effect.
- **Effect not loaded after enabling in config** — force it: `qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect kde-show-desk-animation`.
- **Left-click on desktop does nothing** — verify your config: `grep -A1 ActionPlugins ~/.config/plasma-org.kde.plasma.desktop-appletsrc`. The line should read `LeftButton;NoModifier=kde-show-desk-animation`. Also verify the plugin is on Plasma's plugin search path:
  ```
  echo $QT_PLUGIN_PATH
  ls ~/.local/lib/qt6/plugins/plasma/containmentactions/
  ```
- **Background flickers during scatter** — bug, please open an issue. Should only happen if Plasma decided to animate the wallpaper through a different effect.
- **Plasma update broke the C++ plugin** — Plasma 6's containment-action API is stable but not frozen. Rebuild: `./install.sh` again.

---

## Project layout

```
kde-show-desk-animation/
├── install.sh                       # build + install everything
├── uninstall.sh                     # remove everything
├── containment-action/              # C++ Plasma plugin (mouse-click trigger)
│   ├── CMakeLists.txt
│   ├── metadata.json
│   ├── showdesktopaction.cpp
│   └── showdesktopaction.h
└── kwin-effect/                     # KWin JS effect (scatter animation)
    ├── metadata.json
    └── contents/code/main.js
```

---

## License

[MIT](LICENSE)

---

## Contributing

PRs welcome. Things on the wishlist:

- [ ] Optional fade-out delay so windows on top exit first
- [ ] Configuration UI (KCM) for animation duration / edge direction
- [ ] Skip windows that match user-supplied class filter
- [ ] Optional zoom-down so windows shrink slightly on exit (Mission Control vibe)
