#!/usr/bin/env bash
# Runs the built make-stick against scsi_debug disks and prints one PASS/FAIL line per G1 case; exits 1 on any FAIL. Needs root (re-execs itself with sudo).
self=$(realpath "$0")
repo=$(realpath "${1:-.}")
[ "$(id -u)" = 0 ] || exec sudo "$self" "$repo"
exec </dev/null

fails=0
check() {
  if "${@:2}"; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    fails=$((fails + 1))
    sed 's/^/    /' <<<"${out:-}" >&2
  fi
}

as_user() { if [ -n "${SUDO_USER:-}" ]; then sudo -Hu "$SUDO_USER" "$@"; else "$@"; fi; }

tmp=$(mktemp -d)
mnt=$tmp/mnt
mkdir "$mnt"
loaded=0
cleanup() {
  mountpoint -q "$mnt" && umount "$mnt"
  dmsetup remove --retry stick-test 2>/dev/null
  [ "$loaded" = 0 ] || unload
  rm -rf "$tmp"
}
trap cleanup EXIT

# Only a scsi_debug disk, found by its model, is ever written.
scsi_debug_disk() { lsblk -dno NAME,MODEL | awk '$2 == "scsi_debug" {print "/dev/" $1}'; }

unload() {
  udevadm settle
  for _ in $(seq 25); do modprobe -r scsi_debug 2>/dev/null && return 0; sleep 0.2; done
  modprobe -r scsi_debug
}

newdisk() {
  if [ "$loaded" = 1 ]; then unload || exit 1; fi
  loaded=0
  [ -z "$(scsi_debug_disk)" ] || { echo "a scsi_debug disk exists already" >&2; exit 1; }
  modprobe scsi_debug dev_size_mb=2048 removable="$1" || exit 1
  loaded=1
  for _ in $(seq 50); do
    disk=$(scsi_debug_disk)
    [ -n "$disk" ] && break
    sleep 0.2
  done
  [ -n "$disk" ] || { echo "scsi_debug disk did not appear" >&2; exit 1; }
  udevadm settle
}

wait_for() { for _ in $(seq 50); do [ -b "$1" ] && return 0; sleep 0.2; done; return 1; }

head64() { dd if="$disk" bs=1M count=64 status=none | sha256sum; }
attempt() { out=$(printf '%s' "$3" | "$ms" "$1" "$2" 2>&1); rc=$?; }
refused() { [ "$rc" -ne 0 ] && grep -q -- "$1" <<<"$out" && [ "$(head64)" = "$before" ]; }

iso_intact() {
  local size diffs rc
  size=$(stat -c %s "$iso")
  diffs=$(cmp -l -n "$size" "$iso" "$disk")
  rc=$?
  [ "$rc" -le 1 ] && ! awk '$1 < 447 || $1 > 510 {found = 1} END {exit !found}' <<<"$diffs"
}

wrote_all() {
  [ "$rc" = 0 ] \
    && [ "$(sfdisk -d "$disk" | grep -c '^/dev/')" = 3 ] \
    && [ "$(blkid -p -s LABEL -o value "${disk}3")" = STICK-SECRETS ] \
    && mount -o ro "${disk}3" "$mnt" \
    && [ "$(stat -c %a "$mnt/github-key")" = 600 ] \
    && cmp -s "$mnt/github-key" "$key" \
    && [ "$(stat -c %a "$mnt/wifi.nmconnection")" = 600 ] \
    && grep -q '^ssid=test-ssid$' "$mnt/wifi.nmconnection" \
    && grep -q '^psk=test-pass$' "$mnt/wifi.nmconnection" \
    && umount "$mnt" \
    && iso_intact
}

no_wifi_profile() {
  [ "$rc" = 0 ] \
    && mount -o ro "${disk}3" "$mnt" \
    && [ -e "$mnt/github-key" ] \
    && [ ! -e "$mnt/wifi.nmconnection" ]
  local ok=$?
  umount "$mnt"
  return "$ok"
}

remade_stick() {
  attempt "$disk" "$key" $'yes\ntest-ssid\ntest-pass\n'
  [ "$rc" = 0 ] || return 1
  attempt "$disk" "$key" $'yes\n\n'
  [ "$rc" = 0 ] \
    && [ "$(blkid -p -s LABEL -o value "${disk}3")" = STICK-SECRETS ] \
    && ! grep -aq test-pass "${disk}3"
}

bad_key_or_password() {
  refused 'private key' || return 1
  chmod 644 "$key"
  attempt "$disk" "$key" $'yes\n'
  chmod 600 "$key"
  refused 'bad permissions' || return 1
  attempt "$disk" "$key" $'yes\nsome-ssid\n1234567\n'
  refused 'password' || return 1
  attempt "$disk" "$key" $'yes\nan-ssid-longer-than-thirty-two-bytes\ntest-pass\n'
  refused 'not valid'
}

echo 'building make-stick' >&2
ms=$(cd "$repo" && as_user nix build --no-link --print-out-paths .#make-stick) || { echo 'FAIL G1 make-stick builds'; exit 1; }
ms=$ms/bin/make-stick
iso=$(find "$(cd "$repo" && as_user nix build --no-link --print-out-paths .#installer-iso)" -type f -name '*.iso')

key=$tmp/key
ssh-keygen -q -t ed25519 -N '' -f "$key"

newdisk 0
before=$(head64)
attempt "$disk" "$key" $'yes\n'
check "G1 refuses a non-removable disk" refused removable

newdisk 1
echo ',64MiB,L' | sfdisk -q "$disk"
wait_for "${disk}1" || exit 1
before=$(head64)
attempt "${disk}1" "$key" $'yes\n'
check "G1 refuses a partition" refused 'whole disk'

mkfs.ext4 -q "${disk}1"
mount "${disk}1" "$mnt"
sync
before=$(head64)
attempt "$disk" "$key" $'yes\n'
check "G1 refuses a mounted disk" refused mounted
umount "$mnt"

dmsetup create stick-test --table "0 2048 linear $disk 0"
before=$(head64)
attempt "$disk" "$key" $'yes\n'
check "G1 refuses a held disk" refused 'in use'
dmsetup remove --retry stick-test

before=$(head64)
attempt "$disk" "$key" $'no\n'
check "G1 refuses without yes" refused 'not confirmed'

before=$(head64)
attempt "$disk" "$key.pub" $'yes\n'
check "G1 refuses a bad key or password" bad_key_or_password

newdisk 1
attempt "$disk" "$key" $'yes\n\n'
check "G1 empty SSID writes no Wi-Fi profile" no_wifi_profile

newdisk 1
attempt "$disk" "$key" $'yes\ntest-ssid\ntest-pass\n'
check "G1 writes image and secrets" wrote_all

newdisk 1
check "G1 re-made stick keeps no old secrets" remade_stick

exit $((fails > 0))
