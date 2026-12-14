#!/usr/bin/bash
# Desktop preview: boots the real Solace session (niri + shell) headlessly
# inside the built image and saves screenshots to /out. Used by
# .github/workflows/preview.yml so every change can be looked at before release.
#   podman run -v "$PWD:/repo:ro" -v "$PWD/shots:/out" IMAGE bash /repo/tests/visual/run.sh
set -euo pipefail

# Test-only tools (not shipped): a headless host compositor and a screenshot tool.
dnf -y -q install sway grim dbus-daemon dbus-tools >/dev/null
# Fedora gives sway a file capability, which containers refuse to exec; a plain copy has none.
cp /usr/bin/sway /usr/local/bin/sway-test

# Overlay the working tree, so shell and branding changes can be previewed
# without waiting for a full image build.
cp -a /repo/system_files/. /
chmod 0755 /usr/bin/solace /usr/bin/solace-session /usr/bin/solace-terminal /usr/libexec/solace-autostage
sed -i "s|^Exec=kitty|Exec=solace-terminal|" /usr/share/applications/kitty.desktop
for f in foot footclient foot-server; do
  [ -f "/usr/share/applications/$f.desktop" ] && echo "NoDisplay=true" >> "/usr/share/applications/$f.desktop"
done
bash /repo/build_files/branding.sh >/dev/null

{
  echo "== image"; grep -E "PRETTY_NAME|SOLACE_BUILD" /usr/lib/os-release
  echo "== quickshell"; quickshell --version
  echo "== qt6-qtsvg plugins"; rpm -ql qt6-qtsvg | grep plugins
  echo "== Papirus icons used by the dock"
  for i in firefox org.gnome.Nautilus kitty org.gnome.TextEditor application-x-executable; do
    printf '%-28s %s\n' "$i" "$(find /usr/share/icons/Papirus-Dark /usr/share/icons/Papirus -name "$i.svg" 2>/dev/null | head -1)"
  done
  echo "== Papirus-Dark index"; grep -E "^Inherits|^Directories" /usr/share/icons/Papirus-Dark/index.theme | cut -c1-200
  echo "== firefox desktop entries"; ls /usr/share/applications | grep -i -E "firefox|mozilla"
  echo "== polkit rule"; ls -l /usr/share/polkit-1/rules.d/50-solace.rules
} > /out/info.txt 2>&1 || true

useradd -m -G wheel solace 2>/dev/null || true
chmod 0777 /out
runuser -u solace -- dbus-run-session -- bash /repo/tests/visual/session.sh
