#!/usr/bin/bash
# Runs as the test user inside dbus-run-session. See run.sh.
set -u
OUT=/out
export HOME=/home/$(id -un)
export XDG_RUNTIME_DIR="/tmp/xdg-$(id -u)"
mkdir -p -m 0700 "$XDG_RUNTIME_DIR"
export LIBGL_ALWAYS_SOFTWARE=1          # no GPU on the CI runner: Mesa llvmpipe

# 1. Host compositor: sway on a virtual 1920x1080 screen.
cat > /tmp/sway.conf <<'CONF'
output HEADLESS-1 resolution 1920x1080 position 0 0 scale 1
default_border none
default_floating_border none
CONF
WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
  /usr/local/bin/sway-test -c /tmp/sway.conf > "$OUT/sway.log" 2>&1 &
for _ in $(seq 40); do [ -S "$XDG_RUNTIME_DIR/wayland-1" ] && break; sleep 0.5; done
HOST=wayland-1

shot() { sleep "${2:-4}"; WAYLAND_DISPLAY=$HOST grim -o HEADLESS-1 "$OUT/$1.png" && echo "shot $1"; }

# Non-default settings, so the generated niri config (~/.config/solace/niri.kdl)
# exercises the riskier syntax: disabled flags, layout variants, output blocks.
mkdir -p ~/.config/solace
cat > ~/.config/solace/settings.json <<'JSON'
{ "keyboardLayouts": "us,de(nodeadkeys)", "keyboardOptions": "grp:alt_shift_toggle",
  "mouseAccel": false, "mouseNatural": true, "touchpadTap": false, "touchpadDwt": false,
  "focusFollowsMouse": false, "gaps": 14, "clock24": true, "hotCorner": false,
  "widgetWeather": true, "widgetStats": true, "widgetNotes": true, "widgetCalendar": false,
  "weatherPlace": "Denver, United States", "weatherLat": 39.7392, "weatherLon": -104.9847, "weatherFahrenheit": true,
  "lastSeenBuild": "BUILD_PLACEHOLDER",
  "outputs": { "winit": { "scale": 1 }, "DP-9": { "mode": "2560x1440@143.973", "scale": 1.25, "x": 1920, "y": 0 } } }
JSON
sed -i "s/BUILD_PLACEHOLDER/$(. /usr/lib/os-release; echo "${SOLACE_BUILD:-}")/" ~/.config/solace/settings.json

# A few things on the desktop.
mkdir -p ~/Desktop/Projects ~/Desktop/Documents
printf "Groceries\n- coffee\n" > ~/Desktop/notes.txt
cp /usr/share/solace/wallpapers/day-1920x1080.png ~/Desktop/"Aurora day.png"
: > ~/Desktop/report.pdf
cp /usr/share/applications/org.mozilla.firefox.desktop ~/Desktop/ 2>/dev/null
printf "Ship Solace 15\n- App Store\n- backups\n" > ~/.config/solace/notes.txt

# First login: solace-session seeds the defaults; niri must accept them.
cp /usr/share/solace/niri/settings-default.kdl ~/.config/solace/niri.kdl
{ echo "== first-login defaults: niri validate"; niri validate -c /usr/share/solace/niri/config.kdl 2>&1; echo "exit=$?"; } > "$OUT/niri-default.txt" 2>&1

# 2. The real Solace session (same environment as solace-session), nested in sway.
(
  export WAYLAND_DISPLAY=$HOST XDG_CURRENT_DESKTOP=niri XDG_SESSION_DESKTOP=solace
  export QT_QPA_PLATFORM=wayland QT_QPA_PLATFORMTHEME=gtk3
  export NIRI_CONFIG=/usr/share/solace/niri/config.kdl
  exec niri > "$OUT/session.log" 2>&1
) &
for _ in $(seq 60); do NIRI_SOCKET=$(ls "$XDG_RUNTIME_DIR"/niri.*.sock 2>/dev/null | head -1); [ -n "$NIRI_SOCKET" ] && break; sleep 0.5; done
export NIRI_SOCKET
echo "niri socket: $NIRI_SOCKET"
NIRI_WL=$(basename "$NIRI_SOCKET" | cut -d. -f2)   # e.g. wayland-2: the display the shell runs on
QS=(env WAYLAND_DISPLAY="$NIRI_WL" qs -p /usr/share/solace/shell ipc call)

shot 01-desktop-night 20

# The shell has written the generated config by now; niri must accept it.
{
  echo "== ~/.config/solace/niri.kdl"; cat ~/.config/solace/niri.kdl || echo "(not written)"
  echo "== niri validate"; niri validate -c /usr/share/solace/niri/config.kdl 2>&1; echo "exit=$?"
} > "$OUT/niri-config.txt" 2>&1

# Simulated update: available → downloading.
WL="env WAYLAND_DISPLAY=$NIRI_WL"
echo '{"state":"available","version":"14.2.99","checked":1765700000}' > /run/solace/update.json
shot 30-update-available 4
{ echo '{"type":"SolaceBegin"}'
  echo '{"type":"ProgressBytes","task":"pulling","description":"Pulling","id":"img","bytesCached":0,"bytes":512000000,"bytesTotal":1240000000,"stepsCached":0,"steps":12,"stepsTotal":40,"subtasks":[]}'; } > /run/solace/stage.jsonl
shot 31-update-progress 3
echo '{"type":"SolaceDone","ok":true}' >> /run/solace/stage.jsonl
sleep 2

# Clipboard history
$WL wl-copy "Meet at the café at 4 — bring the slides"; sleep 1
$WL wl-copy "https://rentora-usa.github.io/solace-linux.github.io/"; sleep 1
$WL wl-copy "solace install org.gimp.GIMP"; sleep 1
"${QS[@]}" clipboard toggle; shot 32-clipboard 3
"${QS[@]}" clipboard toggle

# Screenshot preview card
mkdir -p ~/Pictures/Screenshots; sleep 2
cp /usr/share/solace/wallpapers/night-1920x1080.png ~/Pictures/Screenshots/"Solace test.png"
shot 35-screenshot-toast 3

# App Store: discover, an app page, search (needs the Flathub catalog fetched in run.sh)
"${QS[@]}" store toggle; shot 36-store-discover 8
"${QS[@]}" store app org.gimp.GIMP; shot 37-store-app 6
"${QS[@]}" store search photo; shot 38-store-search 3
"${QS[@]}" store toggle
# Launcher: the catalog lets it suggest apps to install
"${QS[@]}" launcher search "12*7"; shot 39-launcher-math 2
"${QS[@]}" launcher search "gimp"; shot 40-launcher-store 2
"${QS[@]}" launcher close

# What's new
"${QS[@]}" whatsnew open; shot 34-whatsnew 3
"${QS[@]}" whatsnew close

"${QS[@]}" launcher toggle; shot 02-launcher
"${QS[@]}" launcher close
"${QS[@]}" control toggle; shot 03-control-center
"${QS[@]}" control toggle
n=10
for p in network bluetooth sound displays input printers phone power appearance desktop apps datetime system backup about; do
  "${QS[@]}" settings open "$p"; shot "s$n-settings-$p" 3; n=$((n + 1))
done
"${QS[@]}" settings toggle

niri msg action spawn -- solace-terminal
shot 06-terminal 8
niri msg action spawn -- nautilus; sleep 5
"${QS[@]}" switcher next; shot 33-switcher 2
"${QS[@]}" switcher cancel
niri msg action close-window; sleep 1
niri msg action close-window

"${QS[@]}" phase set day; shot 07-desktop-day 8
"${QS[@]}" phase set night

WAYLAND_DISPLAY="$NIRI_WL" qs log -p /usr/share/solace/shell > "$OUT/shell.log" 2>&1
kitty +runpy "from kitty.constants import config_dir; print('kitty config dir:', config_dir)" >> "$OUT/shell.log" 2>&1

# 3. The login screen, in SDDM's own test mode.
niri msg action quit --skip-confirmation 2>/dev/null; sleep 2
WAYLAND_DISPLAY=$HOST QT_QPA_PLATFORM=wayland \
  sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/solace > "$OUT/greeter.log" 2>&1 &
shot 08-login 10
exit 0
