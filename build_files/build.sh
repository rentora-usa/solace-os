#!/usr/bin/bash
# Builds the Solace OS image layer. Runs once inside the Containerfile.
set -euxo pipefail

# ---------------------------------------------------------------- repos
dnf -y install dnf5-plugins
dnf -y copr enable yalter/niri

# ---------------------------------------------------------------- packages
PACKAGES=(
  # compositor + shell
  niri xwayland-satellite
  # runtime libraries for Quickshell (compiled in the Containerfile against this exact Qt)
  qt6-qtbase qt6-qtbase-gui qt6-qtdeclarative qt6-qtwayland qt6-qtsvg qt6-qtshadertools
  jemalloc pipewire-libs libdrm mesa-libgbm polkit-libs pam libxcb
  xdg-desktop-portal-gnome xdg-desktop-portal-gtk
  gnome-keyring lxqt-policykit swayidle
  # login + boot splash
  sddm sddm-x11 xorg-x11-server-Xorg xorg-x11-drv-libinput xorg-x11-xauth qt6-qtsvg qt6-qtdeclarative
  plymouth plymouth-plugin-script plymouth-plugin-two-step
  # graphics, audio, network, power
  mesa-dri-drivers mesa-vulkan-drivers linux-firmware
  pipewire pipewire-pulseaudio wireplumber
  NetworkManager NetworkManager-wifi NetworkManager-bluetooth network-manager-applet
  bluez upower power-profiles-daemon brightnessctl playerctl
  # virtual machine integration (mouse, resize, clipboard); each only runs inside its own hypervisor
  virtualbox-guest-additions spice-vdagent qemu-guest-agent open-vm-tools-desktop
  # desktop surfaces: terminal, files, editor, browser
  kitty nautilus gnome-text-editor loupe firefox
  gvfs gvfs-mtp gvfs-smb file-roller
  # theming
  adw-gtk3-theme papirus-icon-theme
  rsms-inter-fonts jetbrains-mono-fonts-all
  google-noto-sans-fonts google-noto-emoji-fonts
  # tooling used by the shell and the solace CLI
  flatpak jq fd-find wl-clipboard curl unzip git
  # Settings: default apps, keyboard layouts, icon cache, advanced network editor
  xdg-utils xkeyboard-config gtk-update-icon-cache nm-connection-editor
  librsvg2-tools
  # Store backend (libflatpak from Python)
  python3 python3-gobject flatpak-libs
  # printing, scanning, network discovery
  cups cups-filters cups-pk-helper system-config-printer avahi nss-mdns
  sane-backends sane-backends-drivers-scanners simple-scan
  # backup, file pickers
  rsync zenity
)
dnf -y install --setopt=install_weak_deps=False "${PACKAGES[@]}"

# Everyday apps and desktop tools. Names drift between Fedora releases, so these
# may be skipped individually; the checks below report what landed.
APPS=(gnome-calculator gnome-system-monitor papers showtime baobab gnome-disk-utility snapshot gnome-clocks)
TOOLS=(cliphist wlsunset swappy libnotify kde-connect gamemode)
dnf -y install --setopt=install_weak_deps=False --skip-unavailable "${APPS[@]}" "${TOOLS[@]}"
rpm -q papers >/dev/null || dnf -y install --setopt=install_weak_deps=False evince
rpm -q showtime >/dev/null || dnf -y install --setopt=install_weak_deps=False totem
for p in "${APPS[@]}" "${TOOLS[@]}"; do rpm -q "$p" >/dev/null 2>&1 && echo "app ok: $p" || echo "app MISSING: $p"; done
# The shell depends on these tools; fail loudly if any is missing.
for b in cliphist wlsunset notify-send wl-copy; do command -v "$b" >/dev/null || { echo "missing $b"; exit 1; }; done
# The Store talks to Flatpak through GObject introspection.
python3 -c "import gi; gi.require_version('Flatpak', '1.0'); from gi.repository import Flatpak; print('store backend ok, arch', Flatpak.get_default_arch())"
python3 -m py_compile /usr/libexec/solace-store && rm -rf /usr/libexec/__pycache__
for b in lpstat rsync zenity; do command -v "$b" >/dev/null || { echo "missing $b"; exit 1; }; done

# Game controllers (Steam Input, Steam Deck, VR) need udev access rules; Valve publishes them.
curl -fsSL -o /usr/lib/udev/rules.d/60-steam-input.rules https://raw.githubusercontent.com/ValveSoftware/steam-devices/master/60-steam-input.rules || echo "warning: couldn't fetch steam input rules"
curl -fsSL -o /usr/lib/udev/rules.d/60-steam-vr.rules https://raw.githubusercontent.com/ValveSoftware/steam-devices/master/60-steam-vr.rules || echo "warning: couldn't fetch steam vr rules"
# KDE Connect (phone link) needs its ports open if a firewall is present.
command -v firewall-offline-cmd >/dev/null && firewall-offline-cmd --add-service=kdeconnect || true

dnf -y copr disable yalter/niri

# Quickshell uses private Qt APIs: refuse to ship an image where it was built
# against a different Qt than the one installed, or the desktop will not start.
built_qt=$(cat /usr/share/solace/quickshell-built-with-qt)
image_qt=$(rpm -q --qf "%{VERSION}" qt6-qtbase)
if [ "$built_qt" != "$image_qt" ]; then
  echo "Quickshell was built for Qt $built_qt but the image has Qt $image_qt" >&2
  exit 1
fi
quickshell --version

# ---------------------------------------------------------------- fonts not packaged in Fedora
FONTDIR=/usr/share/fonts/solace
mkdir -p "$FONTDIR"
curl -fsSL -o "$FONTDIR/SpaceGrotesk.ttf" \
  "https://github.com/google/fonts/raw/main/ofl/spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf"
curl -fsSL -o "$FONTDIR/MaterialSymbolsRounded.ttf" \
  "https://github.com/google/material-design-icons/raw/master/variablefont/MaterialSymbolsRounded%5BFILL,GRAD,opsz,wght%5D.ttf"
fc-cache -f

# ---------------------------------------------------------------- branding assets
bash /tmp/build/branding.sh

# ---------------------------------------------------------------- identity
sed -i \
  -e "s|^NAME=.*|NAME=\"Solace OS\"|" \
  -e "s|^PRETTY_NAME=.*|PRETTY_NAME=\"Solace OS ${SOLACE_VERSION} (${SOLACE_CODENAME})\"|" \
  -e "s|^VERSION=.*|VERSION=\"${SOLACE_VERSION} (${SOLACE_CODENAME})\"|" \
  -e "s|^LOGO=.*|LOGO=solace-logo|" \
  -e "s|^HOME_URL=.*|HOME_URL=\"https://rentora-usa.github.io/solace-linux.github.io/\"|" \
  /usr/lib/os-release
grep -q '^VARIANT_ID=' /usr/lib/os-release \
  && sed -i 's|^VARIANT_ID=.*|VARIANT_ID=solace|' /usr/lib/os-release \
  || echo 'VARIANT_ID=solace' >> /usr/lib/os-release
echo "SOLACE_BUILD=${SOLACE_BUILD}" >> /usr/lib/os-release
echo "SOLACE_CODENAME=${SOLACE_CODENAME}" >> /usr/lib/os-release
# A fresh install is called "solace" on the network until its owner renames it.
echo "DEFAULT_HOSTNAME=solace" >> /usr/lib/os-release

# ---------------------------------------------------------------- session
# Solace ships its own session entry; hide the bare niri one to avoid confusion.
rm -f /usr/share/wayland-sessions/niri.desktop
chmod 0755 /usr/bin/solace /usr/bin/solace-session /usr/bin/solace-terminal /usr/libexec/solace-*
# Opening the terminal from the launcher or dock goes through solace-terminal too (VM-safe).
sed -i "s|^Exec=kitty|Exec=solace-terminal|" /usr/share/applications/kitty.desktop
grep -q "^Exec=solace-terminal" /usr/share/applications/kitty.desktop
# foot comes in as a dependency; kitty is the Solace terminal, so keep foot out of the launcher.
for f in foot footclient foot-server; do
  [ -f "/usr/share/applications/$f.desktop" ] && echo "NoDisplay=true" >> "/usr/share/applications/$f.desktop"
done

# Flathub for sandboxed apps (the default install target of `solace install`)
mkdir -p /etc/flatpak/remotes.d
curl -fsSL -o /etc/flatpak/remotes.d/flathub.flatpakrepo https://dl.flathub.org/repo/flathub.flatpakrepo

# Default GNOME/GTK settings (fonts, icons, dark scheme until the shell takes over)
glib-compile-schemas /usr/share/glib-2.0/schemas

# ---------------------------------------------------------------- boot splash
plymouth-set-default-theme solace
KVER=$(ls /usr/lib/modules | head -n1)
dracut --no-hostonly --add ostree --kver "$KVER" --reproducible --zstd -f "/usr/lib/modules/$KVER/initramfs.img"

# ---------------------------------------------------------------- services
systemctl set-default graphical.target
systemctl enable sddm.service NetworkManager.service bluetooth.service \
                 power-profiles-daemon.service cups.socket avahi-daemon.service \
                 power-profiles-daemon.service solace-stage.timer \
                 solace-check.timer solace-update-splash.service
# Fedora's stock auto-updater applies AND reboots. Solace only stages; the user reboots.
# Per-user: daily backups (does nothing until a drive is chosen in Settings → Backup)
systemctl --global enable solace-backup.timer
systemctl disable bootc-fetch-apply-updates.timer || true
systemctl mask bootc-fetch-apply-updates.timer || true
