#!/usr/bin/env bash
set -euo pipefail

pick_install_dir() {
  if [[ -d "${HOME}/bin" || ":${PATH}:" == *":${HOME}/bin:"* ]]; then
    printf '%s\n' "${HOME}/bin"
    return
  fi

  printf '%s\n' "${HOME}/.local/bin"
}

install_dir="${1:-$(pick_install_dir)}"
wrapper_path="${install_dir}/codex"

if [[ ! -e "${wrapper_path}" ]]; then
  printf 'No Codex wrapper found at %s\n' "${wrapper_path}"
  exit 0
fi

if ! grep -q 'CODEX_AUDIO_CUE_WRAPPER_SIGNATURE=v1' "${wrapper_path}" 2>/dev/null; then
  printf 'Refusing to remove unmanaged file at %s\n' "${wrapper_path}" >&2
  exit 1
fi

rm -f "${wrapper_path}"
printf 'Removed managed Codex wrapper from %s\n' "${wrapper_path}"
