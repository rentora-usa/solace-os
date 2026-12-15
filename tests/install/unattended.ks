# Answers for an unattended test install (appended to the ISO's own kickstart).
# Wipes the whole virtual disk: only ever used on a throwaway VM in CI.
text
lang en_US.UTF-8
keyboard us
timezone UTC --utc
network --bootproto=dhcp --activate
zerombr
clearpart --all --initlabel --disklabel=gpt
autopart --nohome --type=btrfs
bootloader --append="console=tty0 console=ttyS0,115200"
rootpw --lock
user --name=tester --password=solace-test --plaintext --groups=wheel
poweroff

%post --erroronfail
# Report back on the serial console once the installed system reaches the login screen.
cat > /etc/solace-installtest.sh <<'EOF'
#!/bin/sh
sleep 20
. /usr/lib/os-release
{
  echo "SOLACE-TEST version: $PRETTY_NAME build ${SOLACE_BUILD:-?}"
  echo "SOLACE-TEST image: $(bootc status --format=json 2>/dev/null | jq -r '.status.booted.image.image.image // "unknown"')"
  echo "SOLACE-TEST sddm: $(systemctl is-active sddm)"
  echo "SOLACE-TEST state: $(systemctl is-system-running)"
  echo "SOLACE-TEST failed units: $(systemctl --failed --no-legend --plain | awk '{print $1}' | tr '\n' ' ')"
  echo "SOLACE-TEST user: $(id tester 2>&1)"
  echo "SOLACE-TEST root fs: $(findmnt -no FSTYPE /sysroot 2>/dev/null || findmnt -no FSTYPE /)"
  echo "SOLACE-TEST-DONE"
} > /dev/ttyS0 2>&1
EOF
chmod 0755 /etc/solace-installtest.sh
cat > /etc/systemd/system/solace-installtest.service <<'EOF'
[Unit]
Description=Report install-test results on the serial console
After=graphical.target sddm.service

[Service]
Type=oneshot
ExecStart=/bin/sh /etc/solace-installtest.sh

[Install]
WantedBy=graphical.target
EOF
mkdir -p /etc/systemd/system/graphical.target.wants
ln -sf ../solace-installtest.service /etc/systemd/system/graphical.target.wants/solace-installtest.service
%end
