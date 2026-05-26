#!/usr/bin/env bash
# kde-show-desk-animation — uninstaller
set -e

PLUGIN_ID="kde-show-desk-animation"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info() { printf "${GREEN}==>${NC} %s\n" "$*"; }
warn() { printf "${YELLOW}!!${NC} %s\n" "$*"; }

# ---- 1. Unbind mouse action ----

APPLET_RC="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
if [ -f "$APPLET_RC" ]; then
    info "Removing LeftButton bind for $PLUGIN_ID from $APPLET_RC"
    python3 - "$APPLET_RC" "$PLUGIN_ID" <<'PY'
import sys, pathlib
path, plugin_id = pathlib.Path(sys.argv[1]), sys.argv[2]
text = path.read_text()
lines = text.splitlines()
out = []
for line in lines:
    if line.strip() == f"LeftButton;NoModifier={plugin_id}":
        continue
    out.append(line)
path.write_text("\n".join(out) + "\n")
PY
fi

# ---- 2. Disable + unload effect ----

info "Disabling KWin effect"
kwriteconfig6 --file kwinrc --group Plugins --key "${PLUGIN_ID}Enabled" false
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect "$PLUGIN_ID" 2>/dev/null || true

# ---- 3. Remove KWin effect package ----

if kpackagetool6 --type=KWin/Effect --list 2>/dev/null | grep -qx "$PLUGIN_ID"; then
    info "Removing KWin effect package"
    kpackagetool6 --type=KWin/Effect --remove "$PLUGIN_ID" >/dev/null || true
fi
rm -rf "$HOME/.local/share/kwin/effects/$PLUGIN_ID"

# ---- 4. Remove containment plugin .so ----

USER_PLUGIN_DIR="$HOME/.local/lib/qt6/plugins/plasma/containmentactions"
SO_PATH="$USER_PLUGIN_DIR/${PLUGIN_ID}.so"
if [ -f "$SO_PATH" ]; then
    info "Removing containment plugin: $SO_PATH"
    rm -f "$SO_PATH"
fi

# ---- 5. Remove session env hook ----

ENV_HOOK="$HOME/.config/plasma-workspace/env/${PLUGIN_ID}.sh"
if [ -f "$ENV_HOOK" ]; then
    info "Removing session env hook: $ENV_HOOK"
    rm -f "$ENV_HOOK"
fi

# ---- 6. Reload ----

info "Reloading KWin and plasmashell"
qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
if pgrep -x plasmashell >/dev/null; then
    kquitapp6 plasmashell >/dev/null 2>&1 || pkill -x plasmashell || true
    sleep 1
    setsid plasmashell </dev/null >/dev/null 2>&1 &
    disown
fi

cat <<EOF

${GREEN}Uninstalled.${NC}
  - Original Plasma defaults restored (right-click context menu, no left-click action).
  - The default eyeonscreen show-desktop animation will be used again. To re-enable it explicitly:
      kwriteconfig6 --file kwinrc --group Plugins --key eyeonscreenEnabled true
      qdbus6 org.kde.KWin /KWin reconfigure
EOF
