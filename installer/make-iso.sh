usage='usage: make-iso <github key file> <output .iso path>'
key=$(realpath "${1:?$usage}")
out=${2:?$usage}

ssh-keygen -y -P '' -f "$key" >/dev/null || {
  echo "$key is not a passphrase-free private key" >&2
  exit 1
}

stage=$(mktemp -d -p /dev/shm)
trap 'rm -rf "$stage"' EXIT
install -m600 "$key" "$stage/github-key"

IFS= read -rp 'Wi-Fi SSID (empty: none): ' ssid
if [ -n "$ssid" ]; then
  IFS= read -rsp 'Wi-Fi password: ' psk
  echo >&2
  { [ "${#psk}" -ge 8 ] && [ "${#psk}" -le 63 ]; } || {
    echo 'Wi-Fi password must be 8 to 63 characters' >&2
    exit 1
  }
  nmcli --offline connection add type wifi con-name wifi ssid "$ssid" wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$psk" >"$stage/wifi.nmconnection"
  chmod 600 "$stage/wifi.nmconnection"
fi

image=$(nix build --no-link --print-out-paths --impure --file "$installer/with-secrets.nix" --arg flake "builtins.getFlake \"$flake\"" --argstr secrets "$stage")
install -m600 "$image/$imageFile" "$out"
sync "$out"
echo "wrote $out: it holds the GitHub key and the Wi-Fi password in plain text, and so does the Nix store until the next 'nix store gc'"
