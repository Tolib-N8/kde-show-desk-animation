# Reddit post drafts

Pick **one** subreddit per post (not multiple at once — that's spam). Recommended order:

1. **r/kde** — main audience, KDE devs and power users
2. **r/linux** — broader reach if r/kde reception is positive
3. **r/unixporn** — only if you record a nice screen capture

---

## Variant A — r/kde

**Title:**
> I made a small Plasma 6 plugin that scatters windows to the screen edges when you left-click the desktop (macOS Mission Control style)

**Body:**

```
Hi all. Just wanted to share a little thing I built for my own Plasma 6 setup.

By default, Plasma's "Show Desktop" animation (the `eyeonscreen` effect) sucks
all windows into the center of the screen. The old `windowaperture` effect that
used to do the "fly to nearest edge" thing got removed in Plasma 6.6, so I wrote
a replacement plus a small containment-action plugin that triggers it on a
left-click on the empty desktop area.

Two parts, both install user-locally — no system files touched:

1. C++ containment-action plugin (`Plasma::ContainmentActions`) — adds a
   left-click handler on the desktop background that toggles
   `org.kde.KWin.showingDesktop` via D-Bus.

2. KWin JavaScript effect — replaces `eyeonscreen` and animates each window's
   Position to the nearest screen edge (plus opacity fade). Wallpaper and docks
   are skipped so the background doesn't flicker.

Source + installer:
https://github.com/Tolib-N8/kde-show-desk-animation

`./install.sh` detects your distro, checks deps, builds the C++ plugin, copies
files to `~/.local/...`, sets `QT_PLUGIN_PATH` via a Plasma session env hook,
installs the KWin effect via `kpackagetool6`, enables it in `kwinrc`, and binds
left-click in `plasma-org.kde.plasma.desktop-appletsrc`. `./uninstall.sh`
reverses everything.

Tested on Plasma 6.6.5 Wayland (Arch). Should work on X11 too.

Happy to take feedback or PRs. A couple of things on the wishlist:
- KCM for animation duration / direction
- Optional staggered exit (top window first)
- Window-class filter
```

---

## Variant B — r/linux (broader audience, more context needed)

**Title:**
> Tiny Plasma 6 add-on: click empty desktop to see your wallpaper (macOS-style scatter animation)

**Body:**

```
For anyone on KDE Plasma 6 who misses the macOS "click the desktop area to peek
at the wallpaper" gesture: I built a small open-source plugin pair that adds
exactly that.

How it works:
- Left-click on the empty desktop background → all windows fly off to the
  nearest screen edge with a quick fade.
- Click again → they fly back to their original positions.

Plasma's built-in "Show Desktop" animation in 6.6 only does center-suck, not
edge-scatter — the old `windowaperture` effect was dropped. So this fills the
gap.

Install is one shell script, installs entirely to ~/.local, no sudo for runtime
(just for build deps).

https://github.com/Tolib-N8/kde-show-desk-animation

Works on Wayland and X11. Tested on Plasma 6.6.5.
```

---

## Posting checklist

- [ ] Add a short screen recording or GIF to the repo (`docs/demo.gif`) and reference it in the README. Reddit users scroll fast — a visual hooks them.
- [ ] If you record a demo: use `wf-recorder` (Wayland) or `peek` / `kdenlive` to capture a 5-10 second loop.
- [ ] Flair the post appropriately on r/kde (e.g., "Tool" or "Customization").
- [ ] Reply to comments — engagement signal helps the post.
- [ ] Don't crosspost the same body verbatim to multiple subs back-to-back.
