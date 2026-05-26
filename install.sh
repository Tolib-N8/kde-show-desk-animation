#!/usr/bin/env bash
# kde-show-desk-animation — installer
# macOS-style "click empty desktop → windows scatter" for KDE Plasma 6 (Wayland/X11).

set -e

PLUGIN_ID="kde-show-desk-animation"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info()  { printf "${GREEN}==>${NC} %s\n" "$*"; }
warn()  { printf "${YELLOW}!!${NC} %s\n" "$*"; }
err()   { printf "${RED}error:${NC} %s\n" "$*" >&2; }
die()   { err "$@"; exit 1; }

# ---- 1. Environment sanity checks ----

if [ "${XDG_CURRENT_DESKTOP:-}" != "KDE" ]; then
    warn "XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-unset} — this is designed for KDE Plasma 6. Continuing anyway."
fi

if [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    die "No display session detected. Run from inside a Plasma session."
fi

# ---- 2. Dependency check ----

deps_bins=(cmake make g++ qdbus6 kwriteconfig6 kpackagetool6 kreadconfig6)
missing=()
for b in "${deps_bins[@]}"; do
    command -v "$b" >/dev/null 2>&1 || missing+=("$b")
done

# Plasma + KF6 dev headers
need_headers=false
[ -f /usr/lib/cmake/Plasma/PlasmaConfig.cmake ] || need_headers=true
[ -f /usr/lib/cmake/KF6CoreAddons/KF6CoreAddonsConfig.cmake ] || need_headers=true

if [ "${#missing[@]}" -gt 0 ] || $need_headers; then
    err "Missing build tools or development headers."
    [ "${#missing[@]}" -gt 0 ] && err "Missing commands: ${missing[*]}"
    $need_headers && err "Missing Plasma / KF6 CMake config files."

    distro=$(. /etc/os-release 2>/dev/null && echo "$ID" || echo "unknown")
    case "$distro" in
        arch|manjaro|endeavouros)
            cat >&2 <<'EOF'

Install on Arch / Manjaro / EndeavourOS:
  sudo pacman -S --needed extra-cmake-modules kcoreaddons kconfig ki18n plasma-activities cmake qt6-base gcc kdoctools

If you also need the Plasma headers (PlasmaConfig.cmake), they come with package "plasma-workspace" or "kf6-frameworks" depending on your repo layout. Usually pulled in by the meta package "plasma".
EOF
            ;;
        debian|ubuntu|kubuntu|neon|pop)
            cat >&2 <<'EOF'

Install on Debian / Ubuntu / KDE neon:
  sudo apt install extra-cmake-modules libkf6coreaddons-dev libkf6config-dev libkf6i18n-dev libplasma-dev cmake qt6-base-dev g++
EOF
            ;;
        fedora|rhel|centos)
            cat >&2 <<'EOF'

Install on Fedora / RHEL:
  sudo dnf install extra-cmake-modules kf6-kcoreaddons-devel kf6-kconfig-devel kf6-ki18n-devel plasma6-libplasma-devel cmake qt6-qtbase-devel gcc-c++
EOF
            ;;
        opensuse*|suse*)
            cat >&2 <<'EOF'

Install on openSUSE:
  sudo zypper install extra-cmake-modules kf6-kcoreaddons-devel kf6-kconfig-devel kf6-ki18n-devel libplasma6-devel cmake qt6-base-devel gcc-c++
EOF
            ;;
        *)
            cat >&2 <<'EOF'

Install the following packages with your distro's package manager:
  - extra-cmake-modules
  - KF6 CoreAddons, Config, I18n (devel/headers)
  - Plasma 6 framework headers (provides PlasmaConfig.cmake)
  - Qt6 Base (devel/headers)
  - cmake, make, gcc/g++
  - kpackagetool6, kwriteconfig6, qdbus6 (usually part of plasma-workspace or kf6-tools)
EOF
            ;;
    esac
    exit 1
fi

# ---- 3. Build containment-action plugin ----

info "Building C++ containment-action plugin..."
cd "$SCRIPT_DIR/containment-action"
mkdir -p build && cd build
cmake .. -DCMAKE_BUILD_TYPE=Release >/dev/null
make -j"$(nproc)" >/dev/null
PLUGIN_SO="$SCRIPT_DIR/containment-action/build/bin/plasma/containmentactions/${PLUGIN_ID}.so"
[ -f "$PLUGIN_SO" ] || die "Build did not produce expected file: $PLUGIN_SO"
info "Build OK: $PLUGIN_SO"

# ---- 4. Install plugin user-local ----

USER_PLUGIN_DIR="$HOME/.local/lib/qt6/plugins/plasma/containmentactions"
info "Installing plugin to $USER_PLUGIN_DIR/"
mkdir -p "$USER_PLUGIN_DIR"
cp -f "$PLUGIN_SO" "$USER_PLUGIN_DIR/"

# ---- 5. Set QT_PLUGIN_PATH for Plasma session ----

ENV_HOOK="$HOME/.config/plasma-workspace/env/${PLUGIN_ID}.sh"
info "Writing session env hook to $ENV_HOOK"
mkdir -p "$(dirname "$ENV_HOOK")"
cat > "$ENV_HOOK" <<'EOF'
#!/bin/sh
# Added by kde-show-desk-animation installer.
# Lets Plasma discover user-local Qt plugins.
export QT_PLUGIN_PATH=$HOME/.local/lib/qt6/plugins:$QT_PLUGIN_PATH
EOF
chmod +x "$ENV_HOOK"
# Apply to current session's user systemd too, so plasmashell restart picks it up.
systemctl --user set-environment QT_PLUGIN_PATH="$HOME/.local/lib/qt6/plugins:${QT_PLUGIN_PATH:-/usr/lib/qt6/plugins}" 2>/dev/null || true

# ---- 6. Install KWin effect ----

info "Installing KWin effect..."
EFFECT_STAGING="$(mktemp -d)"
cp -r "$SCRIPT_DIR/kwin-effect/." "$EFFECT_STAGING/"
# kpackagetool6 has destructive behavior if pointed at the live dir; always install from staging.
if kpackagetool6 --type=KWin/Effect --list 2>/dev/null | grep -qx "$PLUGIN_ID"; then
    info "Effect already installed — upgrading"
    kpackagetool6 --type=KWin/Effect --upgrade "$EFFECT_STAGING" >/dev/null
else
    kpackagetool6 --type=KWin/Effect --install "$EFFECT_STAGING" >/dev/null
fi
rm -rf "$EFFECT_STAGING"

# ---- 7. Configure: enable our effect, disable the conflicting eyeonscreen ----

info "Enabling effect in kwinrc..."
kwriteconfig6 --file kwinrc --group Plugins --key eyeonscreenEnabled false
kwriteconfig6 --file kwinrc --group Plugins --key "${PLUGIN_ID}Enabled" true

# ---- 8. Bind left mouse click on desktop background ----

APPLET_RC="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
if [ ! -f "$APPLET_RC" ]; then
    warn "$APPLET_RC not found — left-click bind skipped. Plasma may not have written this config yet; run KDE once and re-run the installer."
else
    info "Binding LeftButton on empty desktop to $PLUGIN_ID"
    # For every [ActionPlugins][N] section, add LeftButton;NoModifier=<id>
    python3 - "$APPLET_RC" "$PLUGIN_ID" <<'PY'
import sys, re, pathlib
path = pathlib.Path(sys.argv[1])
plugin_id = sys.argv[2]
text = path.read_text()
out = []
in_action_section = False
seen_left = False
for line in text.splitlines():
    if line.startswith("[ActionPlugins]"):
        if in_action_section and not seen_left:
            out.append(f"LeftButton;NoModifier={plugin_id}")
        in_action_section = True
        seen_left = False
        out.append(line)
        continue
    if line.startswith("["):
        if in_action_section and not seen_left:
            out.append(f"LeftButton;NoModifier={plugin_id}")
        in_action_section = False
        seen_left = False
        out.append(line)
        continue
    if in_action_section:
        if line.startswith("LeftButton;NoModifier="):
            line = f"LeftButton;NoModifier={plugin_id}"
            seen_left = True
        elif line.startswith("LeftButton;"):
            seen_left = True
    out.append(line)
if in_action_section and not seen_left:
    out.append(f"LeftButton;NoModifier={plugin_id}")
path.write_text("\n".join(out) + "\n")
PY
fi

# ---- 9. Apply changes ----

info "Reloading KWin..."
qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
# Force-load our effect (Plasma 6.6's "Enabled=true" alone doesn't always trigger load on a running KWin).
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect "$PLUGIN_ID" 2>/dev/null || true
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect eyeonscreen 2>/dev/null || true

info "Restarting plasmashell so it picks up the new plugin path and binding..."
if pgrep -x plasmashell >/dev/null; then
    kquitapp6 plasmashell >/dev/null 2>&1 || pkill -x plasmashell || true
    sleep 1
    QT_PLUGIN_PATH="$HOME/.local/lib/qt6/plugins:${QT_PLUGIN_PATH:-/usr/lib/qt6/plugins}" \
        setsid plasmashell </dev/null >/dev/null 2>&1 &
    disown
fi

cat <<EOF

${GREEN}Done.${NC}
  - Left-click on empty desktop area → windows scatter to nearest screen edges.
  - Click again to bring them back.
  - To pick a different mouse button or modifier, edit ~/.config/plasma-org.kde.plasma.desktop-appletsrc
    Look for [ActionPlugins][N] and change LeftButton;NoModifier to e.g. MiddleButton;NoModifier or LeftButton;ShiftModifier.
  - Uninstall: ./uninstall.sh

If left-click does nothing right away, log out and back in once — that lets the session env hook ($ENV_HOOK) load.
EOF
