#!/usr/bin/env bash
set -uo pipefail

manifest="https://lumo.protondownload.com/desktop/linux/latest.json"
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
file="${dir}/default.nix"
cache="${XDG_CACHE_HOME:-${HOME}/.cache}/lumo-latest"
ttl_minutes=720

current="$(sed -nE 's/^[[:space:]]*version = "([^"]+)";/\1/p' "${file}" | head -n1)"
[[ -n "${current}" ]] || exit 0

if [[ ! -e "${cache}" ]] || [[ -n "$(find "${cache}" -mmin "+${ttl_minutes}" 2>/dev/null)" ]]; then
  mkdir -p "$(dirname "${cache}")" 2>/dev/null
  latest="$(curl -fsSL --max-time 2 "${manifest}" 2>/dev/null \
    | sed -nE 's/^[[:space:]]*"version": "([^"]+)",?/\1/p' | head -n1)"
  if [[ -n "${latest}" ]]; then
    printf '%s\n' "${latest}" >"${cache}" 2>/dev/null
  else
    touch "${cache}" 2>/dev/null
  fi
fi

[[ -s "${cache}" ]] || exit 0
latest="$(head -n1 "${cache}")"

if [[ -n "${latest}" && "${latest}" != "${current}" ]]; then
  printf 'lumo: %s installed → %s available  (run `lumo-update`)\n' \
    "${current}" "${latest}"
fi

exit 0
