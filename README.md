# Solace OS

**An operating system that keeps pace with you.**
Version 14.2 "Aurora". Website: https://rentora-usa.github.io/solace-linux.github.io/

Solace is an atomic, image-based Linux desktop. Each build of this repo is one immutable
OS image (a *snapshot*). Updates are staged whole and applied on reboot, and the previous snapshot
always stays bootable.

| Layer | What Solace uses |
|---|---|
| Base | Fedora bootc (`quay.io/fedora/fedora-bootc`) |
| Updates / rollback | bootc + ostree, wrapped by the `solace` CLI |
| Compositor | [niri](https://github.com/YaLTeR/niri): Wayland, scrollable tiling |
| Desktop shell | Custom, written in [Quickshell](https://quickshell.org) (QML) at `system_files/usr/share/solace/shell` |
| Login / boot | Custom SDDM theme + Plymouth splash |
| Apps | Flatpak (sandboxed) by default; rpm layering on request |
| Type | Space Grotesk (display), Inter (UI), JetBrains Mono (code) |

## The desktop

The desktop is a custom shell, built around the design language of the Solace site:

- **Phase engine** (`services/Theme.qml`): a 0→1 "daylight" value that moves smoothly through
  dawn and dusk. Every colour in the shell is mixed from the site's day and night palettes using it. It also switches
  GTK, libadwaita, Firefox and kitty between light and dark. Super+P locks it to day or night.
- **Living wallpaper**: drawn rather than an image. Amber and teal glows drift slowly, a warm horizon rises at
  dawn and dusk, and a film grain sits on top (the site's `--grain-opacity`).
- **Top bar**: Solace mark, workspace pills, window title, clock, phase indicator, tray, status cluster.
- **Dock**: pinned and running apps, with focus indicators. Clicking a running app cycles through its windows.
- **Launcher** (Super+Space): searches apps, commands and files; `= 2+2` is a calculator; `> cmd` runs a command in a terminal.
- **Notifications**: popups plus a history in the control center, with Do Not Disturb.
- **Control center** (Super+N or click the clock): Wi-Fi, phase, DND, reduce motion, volume and brightness.
- **Settings** (Super+,): live accent preview with editor tokens and a terminal prompt, six accent palettes,
  sunrise and sunset times, motion, a snapshot timeline, and update and rollback controls.
- **Rollback dialog** (Super+Shift+R) and **lock screen** (Super+L, or automatically after 10 minutes idle).

## The `solace` CLI

```
solace status            snapshot 215 · up 3h 12m · 412MB / 16GB
solace update            stage the next snapshot (applies on reboot)
solace rollback          boot back into the previous snapshot
solace install <app>     Flatpak, sandboxed   (--layer for an rpm)
solace remove|search|sync|verify|phase|autostage
```

Snapshot numbers are the CI build number baked into each image version (`14.2.<build>`).

## Building

Images are built on GitHub Actions, so no local Linux machine is needed.

1. Push this repo to GitHub. **Build Solace image** runs and pushes
   `ghcr.io/<owner>/solace-os:latest`.
2. In GitHub → Packages → `solace-os` → Package settings, set visibility to **Public**. Installed
   machines pull updates from there without logging in.
3. Actions → **Build Solace ISO** → *Run workflow*. Download the ISO artifact
   (`solace-14.2-desktop-x86_64.iso` + `.sha256`). Choose `qcow2` for a ready-to-boot VM disk.
4. **Test in a VM first** (virt-manager / GNOME Boxes / VirtualBox with EFI enabled, 4 GB RAM, 30 GB disk).

An existing Fedora Atomic or bootc machine can also switch over directly:
`sudo bootc switch ghcr.io/<owner>/solace-os:latest`.

## Keyboard

| Keys | Action |
|---|---|
| Super+Space | Launcher |
| Super+Enter | Terminal |
| Super+←/→ (Shift to move) | Focus or move columns |
| Super+R / Super+F | Cycle width / maximise |
| Super+[ / Super+] | Stack into or out of a column |
| Super+W | Tabbed column |
| Super+Tab | Overview |
| Ctrl+Alt+1–9 | Switch workspace |
| Super+P | Toggle day/night phase |
| Super+Shift+R | Roll back last update |
| Super+N / Super+, | Control center / Settings |
| Super+L | Lock |
| Super+Shift+/ | All shortcuts |

## Status: what's real vs. what the website claims

| Website claim | Status |
|---|---|
| Atomic updates, one-command rollback, bootable fallbacks | ✅ real (bootc/ostree) |
| Wayland-first compositor, keyboard tiling, persisted layouts | ✅ niri (layouts persist within a session, not across reboots yet) |
| Phase-aware theming | ✅ continuous, shell-wide, and also switches apps |
| Sandboxed apps by default | ✅ via Flatpak for apps installed through `solace install` |
| Granular permission prompts | 🟡 Flatpak portal prompts. No Solace-styled prompt UI yet |
| Declarative config | 🟡 `apps.list` + `solace sync` only; no single system manifest yet |
| Signed images / verified boot | ❌ not yet. Next step: cosign signing in CI + a signature policy |
| ARM64, Server and WSL images | ❌ only x86_64 desktop so far |
| "Try Solace" live session | ❌ the ISO is an installer only |
| 1.8 s boot, 412 MB idle | ❓ unmeasured. Benchmark before publishing these numbers |
| GNOME-based session (download card) | ✗ superseded: Solace uses its own shell on niri |

## Layout

```
Containerfile                 the OS image definition
build_files/build.sh          packages, fonts, branding, services
system_files/                 copied onto / in the image
  usr/share/solace/shell/     the desktop (Quickshell / QML)
  usr/share/solace/niri/      compositor defaults + keybinds
  usr/bin/solace              the CLI
  usr/share/sddm/themes/solace, usr/share/plymouth/themes/solace
  etc/xdg/kitty/              terminal + day/night palettes
iso/config.toml               installer settings
.github/workflows/            image + ISO builds
```

Licensed GPL-3.0.
