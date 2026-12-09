usage='usage: make-stick <device> <github key file>'
dev=$(realpath "${1:?$usage}")
key=$(realpath "${2:?$usage}")

refuse() {
  echo "refusing $dev: $*" >&2
  exit 1
}

ssh-keygen -y -P '' -f "$key" >/dev/null || refuse "$key is not a passphrase-free private key"
[ "$(id -u)" = 0 ] || exec sudo "$0" "$dev" "$key"

[ "$(lsblk -dno TYPE "$dev")" = disk ] || refuse 'not a whole disk'
read -r removable tran <<<"$(lsblk -dno RM,TRAN "$dev")"
{ [ "$removable" = 1 ] || [ "$tran" = usb ]; } || refuse 'not removable and not USB'
[ -z "$(lsblk -no MOUNTPOINTS "$dev")" ] || refuse 'mounted'
name=$(basename "$dev")
for holder in /sys/class/block/"$name"/holders/* /sys/class/block/"$name"/*/holders/*; do
  [ ! -e "$holder" ] || refuse "in use by $(basename "$holder")"
done

lsblk -o NAME,SIZE,MODEL,TRAN "$dev"
read -rp "type yes to erase $dev: " answer
[ "$answer" = yes ] || refuse 'not confirmed'

IFS= read -rp 'Wi-Fi SSID (empty: none): ' ssid
if [ -n "$ssid" ]; then
  IFS= read -rsp 'Wi-Fi password: ' psk
  echo >&2
  { [ "${#psk}" -ge 8 ] && [ "${#psk}" -le 63 ]; } || refuse 'Wi-Fi password must be 8 to 63 characters'
  profile=$(nmcli --offline connection add type wifi con-name wifi ssid "$ssid" wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$psk")
fi

exec 9<"$dev"
flock -x 9

dd if="$iso" of="$dev" bs=4M conv=fsync status=progress

echo ',64MiB,L' | sfdisk --append "$dev"
partx -u "$dev"
for entry in /sys/class/block/"$name"/*/partition; do
  if [ "$(<"$entry")" = 3 ]; then part=/dev/$(basename "$(dirname "$entry")"); fi
done

dd if=/dev/zero of="$part" bs=1M count=64 conv=fsync status=none

stage=$(mktemp -d -p /dev/shm)
trap 'rm -rf "$stage"' EXIT
install -m600 "$key" "$stage/github-key"
if [ -n "$ssid" ]; then
  printf '%s\n' "$profile" >"$stage/wifi.nmconnection"
  chmod 600 "$stage/wifi.nmconnection"
fi
mkfs.ext4 -q -L STICK-SECRETS -d "$stage" "$part"

echo 'stick ready: boot it on the target, then run install-host <host>'
