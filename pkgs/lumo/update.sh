#!/usr/bin/env bash
set -euo pipefail

manifest="https://lumo.protondownload.com/desktop/linux/latest.json"
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
file="${dir}/default.nix"

current="$(sed -nE 's/^[[:space:]]*version = "([^"]+)";/\1/p' "${file}" | head -n1)"

latest="$(curl -fsSL "${manifest}" | sed -nE 's/^[[:space:]]*"version": "([^"]+)",?/\1/p' | head -n1)"

echo "current: ${current}"
echo "latest:  ${latest}"

if [[ -z "${latest}" ]]; then
  echo "Could not determine the latest release." >&2
  exit 1
fi

if [[ "${current}" == "${latest}" ]]; then
  echo "Already up to date."
  exit 0
fi

hash="$(nix store prefetch-file --json --hash-type sha256 \
  "https://lumo.protondownload.com/linux/${latest}/Lumo_${latest}_amd64.deb" \
  | sed -E 's/.*"hash":"([^"]+)".*/\1/')"

sed -i \
  -e "s|version = \"[^\"]*\";|version = \"${latest}\";|" \
  -e "s|hash = \"sha256-[^\"]*\";|hash = \"${hash}\";|" \
  "${file}"

echo "Updated Lumo ${current} -> ${latest}"
