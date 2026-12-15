#!/usr/bin/env bash
# Installs Solace from the ISO onto a blank virtual disk with no one at the keyboard,
# boots the result and checks it reaches the login screen.
#   tests/install/run.sh <installer.iso> <output dir>
# Needs: qemu-system-x86_64 with KVM, OVMF, xorriso, cpio, netpbm, socat.
set -euo pipefail

ISO=$(realpath "$1")
OUT=$(realpath -m "$2")
HERE=$(cd "$(dirname "$0")" && pwd)
WORK=$(mktemp -d)
mkdir -p "$OUT"
trap 'rm -rf "$WORK"' EXIT

CODE=/usr/share/OVMF/OVMF_CODE_4M.fd
cp /usr/share/OVMF/OVMF_VARS_4M.fd "$WORK/vars.fd"

log() { printf '\n== %s\n' "$*"; }

# ------------------------------------------------------------------ unpack boot files
log "reading the ISO"
xorriso -osirrox on -indev "$ISO" -extract /images/pxeboot "$WORK/pxe" -extract /EFI/BOOT/grub.cfg "$WORK/grub.cfg" >/dev/null 2>&1
LABEL=$(xorriso -indev "$ISO" -pvd_info 2>/dev/null | sed -n "s/^Volume Id *: *//p" | head -n1)
ARGS=$(grep -m1 -E '^\s*linux(efi)?\s+/images/pxeboot/vmlinuz' "$WORK/grub.cfg" | sed -E 's/^\s*linux(efi)?\s+\S+\s*//')
KS_PATH=$(grep -oE 'inst\.ks=hd:LABEL=[^ ]*:(/[^ ]+)' <<<"$ARGS" | sed -E 's/.*:(\/[^ ]+)$/\1/' || true)
echo "volume: $LABEL"
echo "grub args: $ARGS"
echo "kickstart: ${KS_PATH:-none}"
[ -n "$KS_PATH" ] || { echo "the ISO has no kickstart; can't make an unattended install"; exit 1; }
xorriso -osirrox on -indev "$ISO" -extract "$KS_PATH" "$WORK/iso.ks" >/dev/null 2>&1
echo "--- kickstart from the ISO"; cat "$WORK/iso.ks"

# ------------------------------------------------------------------ unattended kickstart
# Keep everything the ISO's kickstart does (it installs the Solace image), drop the
# interactive mode, and answer the questions a person would.
{
  grep -vE '^\s*(graphical|text|cmdline)\s*$' "$WORK/iso.ks"
  echo
  cat "$HERE/unattended.ks"
} > "$WORK/solace-test.ks"
cp "$WORK/solace-test.ks" "$OUT/solace-test.ks"
# Anaconda reads a kickstart from the initrd when it's appended as a cpio archive.
( cd "$WORK" && echo solace-test.ks | cpio -o -H newc --quiet > ks.cpio )
cat "$WORK/pxe/initrd.img" "$WORK/ks.cpio" > "$WORK/initrd-test.img"
CMDLINE=$(sed -E 's/\s*inst\.ks=\S+//; s/\s*\bquiet\b//; s/\s*\brhgb\b//' <<<"$ARGS")
CMDLINE="$CMDLINE inst.ks=file:/solace-test.ks inst.text console=ttyS0,115200 inst.notmux"
echo "install cmdline: $CMDLINE"

qemu-img create -f qcow2 "$WORK/disk.qcow2" 40G >/dev/null

QEMU=(qemu-system-x86_64 -machine q35,accel=kvm -cpu host -smp 4 -m 6144
      -drive if=pflash,format=raw,readonly=on,file="$CODE"
      -drive if=pflash,format=raw,file="$WORK/vars.fd"
      -drive file="$WORK/disk.qcow2",if=virtio,format=qcow2
      -netdev user,id=n0 -device virtio-net-pci,netdev=n0
      -device virtio-rng-pci)

# ------------------------------------------------------------------ install
log "installing (unattended)"
start=$(date +%s)
set +e
timeout 50m "${QEMU[@]}" \
  -drive file="$ISO",media=cdrom,readonly=on \
  -kernel "$WORK/pxe/vmlinuz" -initrd "$WORK/initrd-test.img" -append "$CMDLINE" \
  -display none -serial file:"$OUT/install-serial.log" -no-reboot
rc=$?
set -e
echo "installer exited with $rc after $(( ($(date +%s) - start) / 60 )) min"
tail -n 40 "$OUT/install-serial.log" || true
[ $rc -eq 0 ] || { echo "INSTALL FAILED (qemu exit $rc)"; exit 1; }
grep -qiE "traceback|an unknown error has occured|installation failed|kickstart insufficient" "$OUT/install-serial.log" \
  && { echo "INSTALL FAILED (installer reported an error)"; exit 1; }

# ------------------------------------------------------------------ first boot
log "booting the installed system"
"${QEMU[@]}" -device virtio-vga -display none \
  -serial file:"$OUT/boot-serial.log" \
  -qmp unix:"$WORK/qmp.sock",server,nowait &
VM=$!
ok=0
for _ in $(seq 1 120); do
  sleep 5
  if grep -q "SOLACE-TEST-DONE" "$OUT/boot-serial.log" 2>/dev/null; then ok=1; break; fi
  kill -0 $VM 2>/dev/null || break
done

shot() {
  printf '{"execute":"qmp_capabilities"}\n{"execute":"screendump","arguments":{"filename":"%s"}}\n' "$WORK/$1.ppm" \
    | socat - UNIX-CONNECT:"$WORK/qmp.sock" >/dev/null 2>&1 || true
  sleep 2
  [ -f "$WORK/$1.ppm" ] && pnmtopng "$WORK/$1.ppm" > "$OUT/$1.png" 2>/dev/null && echo "screenshot: $1.png"
}
sleep 10
shot login-screen

printf '{"execute":"qmp_capabilities"}\n{"execute":"quit"}\n' | socat - UNIX-CONNECT:"$WORK/qmp.sock" >/dev/null 2>&1 || kill $VM 2>/dev/null || true
wait $VM 2>/dev/null || true

log "results"
grep "SOLACE-TEST" "$OUT/boot-serial.log" | tee "$OUT/results.txt" || true
[ $ok -eq 1 ] || { echo "BOOT FAILED: the installed system never reported in (see boot-serial.log)"; tail -n 60 "$OUT/boot-serial.log"; exit 1; }
grep -q "SOLACE-TEST sddm: active" "$OUT/results.txt" || { echo "BOOT FAILED: the login screen isn't running"; exit 1; }
grep -q "SOLACE-TEST image: " "$OUT/results.txt" || true
echo "INSTALL TEST PASSED"
