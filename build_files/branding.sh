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
