#!/usr/bin/bash
# Desktop preview: boots the real Solace session (niri + shell) headlessly
# inside the built image and saves screenshots to /out. Used by
# .github/workflows/preview.yml so every change can be looked at before release.
#   podman run -v "$PWD:/repo:ro" -v "$PWD/shots:/out" IMAGE bash /repo/tests/visual/run.sh
set -euo pipefail

# Test-only tools (not shipped): a headless host compositor and a screenshot tool.
dnf -y -q install sway grim dbus-daemon dbus-tools >/dev/null
# New runtime packages, so a preview against an older image still works.
dnf -y -q install xdg-utils xkeyboard-config gtk-update-icon-cache nm-connection-editor cliphist wlsunset swappy libnotify \
  python3 python3-gobject flatpak-libs rsync zenity cups-client >/dev/null || true
# Fedora gives sway a file capability, which containers refuse to exec; a plain copy has none.
cp /usr/bin/sway /usr/local/bin/sway-test

# Overlay the working tree, so shell and branding changes can be previewed
# without waiting for a full image build.
cp -a /repo/system_files/. /
chmod 0755 /usr/bin/solace /usr/bin/solace-session /usr/bin/solace-terminal /usr/libexec/solace-*
# The Store reads Flathub's catalog; fetch it as root like the system does.
python3 -m py_compile /usr/libexec/solace-store && rm -rf /usr/libexec/__pycache__ && echo "store backend: syntax ok"
bash -n /usr/libexec/solace-backup && echo "backup helper: syntax ok"
timeout 300 flatpak update --appstream flathub >/dev/null 2>&1 && echo "flathub catalog: fetched" || echo "flathub catalog: unavailable"
sed -i "s|^Exec=kitty|Exec=solace-terminal|" /usr/share/applications/kitty.desktop
for f in foot footclient foot-server; do
  [ -f "/usr/share/applications/$f.desktop" ] && echo "NoDisplay=true" >> "/usr/share/applications/$f.desktop"
done
bash /repo/build_files/branding.sh > /out/branding.log 2>&1 || { echo "branding.sh failed"; cat /out/branding.log; exit 1; }
glib-compile-schemas /usr/share/glib-2.0/schemas

{
  echo "== image"; grep -E "PRETTY_NAME|SOLACE_BUILD" /usr/lib/os-release
  echo "== quickshell"; quickshell --version
  echo "== qt6-qtsvg plugins"; rpm -ql qt6-qtsvg | grep plugins
  echo "== Solace icon theme"; sed -n "1,6p" /usr/share/icons/Solace/index.theme | cut -c1-300
  for i in firefox org.gnome.Nautilus kitty org.gnome.TextEditor solace-settings folder folder-documents user-home; do
    printf "%-24s %s\n" "$i" "$(find -L /usr/share/icons/Solace /usr/share/icons/Papirus/48x48 -name "$i.svg" 2>/dev/null | head -1)"
  done
  echo "== gsettings icon theme"; gsettings get org.gnome.desktop.interface icon-theme
  echo "== firefox desktop entries"; ls /usr/share/applications | grep -i -E "firefox|mozilla"
  echo "== polkit rule"; ls -l /usr/share/polkit-1/rules.d/50-solace.rules
} > /out/info.txt 2>&1 || true

useradd -m -G wheel solace 2>/dev/null || true
# Update status files are written by root services on a real system; here the
# test session writes them itself to simulate a download.
mkdir -p /run/solace && chmod 0777 /run/solace
chmod 0777 /out
runuser -u solace -- dbus-run-session -- bash /repo/tests/visual/session.sh
