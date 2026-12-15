#!/usr/bin/bash
# Renders Solace's branding from the SVG sources in /usr/share/solace/branding.
# Used by build.sh, and by the desktop preview test after overlaying changes.
set -euo pipefail
B=/usr/share/solace/branding

# Logo (same mark as the website), for the boot splash, login screen and os-release LOGO.
mkdir -p /usr/share/pixmaps /usr/share/icons/hicolor/scalable/apps
rsvg-convert -w 256 -h 256 "$B/logo.svg" -o "$B/logo.png"
cp "$B/logo.png" /usr/share/plymouth/themes/solace/logo.png
cp "$B/logo.png" /usr/share/sddm/themes/solace/logo.png
cp "$B/logo.png" /usr/share/pixmaps/solace-logo.png
cp "$B/logo.svg" /usr/share/icons/hicolor/scalable/apps/solace-logo.svg
for s in 16 24 32 48 64 128 256; do
  mkdir -p "/usr/share/icons/hicolor/${s}x${s}/apps"
  rsvg-convert -w "$s" -h "$s" "$B/logo.svg" -o "/usr/share/icons/hicolor/${s}x${s}/apps/solace-logo.png"
done

# Boot splash progress bar
cat > /tmp/progress.svg <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="160" height="3"><defs><linearGradient id="g"><stop offset="0" stop-color="#e7a94c"/><stop offset="1" stop-color="#4fb7b3"/></linearGradient></defs><rect width="160" height="3" rx="1.5" fill="url(#g)"/></svg>
SVG
rsvg-convert /tmp/progress.svg -o /usr/share/plymouth/themes/solace/progress.png

# Wallpapers: one rendering per common resolution, so nothing is scaled at runtime.
W=/usr/share/solace/wallpapers
mkdir -p "$W"
for v in night day; do
  for r in 1920x1080 2560x1440 3840x2160; do
    rsvg-convert -w "${r%x*}" -h "${r#*x}" "$B/wallpaper-$v.svg" -o "$W/$v-$r.png"
  done
done
ls -la "$W"

# ---------------------------------------------------------------- icon theme
# "Solace": our own app icons (dark squircle tiles in amber and teal), Papirus's
# amber folder set promoted to the default folder icons, and Papirus underneath
# for everything else.
T=/usr/share/icons/Solace
P=/usr/share/icons/Papirus
[ -d "$P" ] || { echo "Papirus icon theme missing"; exit 1; }
# Common names some apps and menus ask for, pointing at our icons.
for pair in utilities-terminal:kitty system-file-manager:org.gnome.Nautilus \
            accessories-text-editor:org.gnome.TextEditor image-viewer:org.gnome.Loupe \
            preferences-system:solace-settings preferences-desktop:solace-settings \
            org.gnome.Evince:org.gnome.Papers org.gnome.Totem:org.gnome.Showtime \
            accessories-calculator:org.gnome.Calculator utilities-system-monitor:org.gnome.SystemMonitor \
            camera-photo:org.gnome.Snapshot; do
  ln -sf "${pair#*:}.svg" "$T/scalable/apps/${pair%%:*}.svg"
done
dirs="scalable/apps"
for d in "$P"/*x*/places; do
  size=$(basename "$(dirname "$d")")
  case "$size" in *@*) continue ;; esac
  n=0
  mkdir -p "$T/$size/places"
  for f in "$d"/*-orange*.svg; do
    [ -e "$f" ] || continue
    name=$(basename "$f"); plain=${name/-orange/}
    ln -sf "$(readlink -f "$f")" "$T/$size/places/$plain"
    n=$((n + 1))
  done
  [ "$n" -gt 0 ] && dirs="$dirs,$size/places"
done
echo "$dirs" | grep -q places || { echo "No amber folder icons found in Papirus"; exit 1; }
{
  echo "[Icon Theme]"
  echo "Name=Solace"
  echo "Comment=Solace OS icons, on top of Papirus"
  echo "Inherits=Papirus,Adwaita,hicolor"
  echo "Directories=$dirs"
  echo
  echo "[scalable/apps]"
  echo "Size=128"; echo "MinSize=16"; echo "MaxSize=512"; echo "Context=Applications"; echo "Type=Scalable"
  for sd in ${dirs//,/ }; do
    [ "$sd" = scalable/apps ] && continue
    s=${sd%%x*}
    echo; echo "[$sd]"; echo "Size=$s"; echo "Context=Places"; echo "Type=Fixed"
  done
} > "$T/index.theme"
gtk-update-icon-cache -f -t "$T" >/dev/null 2>&1 || true
echo "Solace icon theme: $(find "$T" \( -type f -o -type l \) -name '*.svg' | wc -l) icons in $dirs"
