#!/usr/bin/env bash
set -euo pipefail

sound_file="${1:-/System/Library/Sounds/Glass.aiff}"
volume="${2:-0.7}"
player="${CODEX_AUDIO_CUE_PLAYER:-/usr/bin/afplay}"

if [[ ! -f "${sound_file}" ]]; then
  printf 'Sound file not found: %s\n' "${sound_file}" >&2
  exit 1
fi

if [[ -x "${player}" ]]; then
  exec "${player}" --volume "${volume}" "${sound_file}"
fi

printf '\a'
