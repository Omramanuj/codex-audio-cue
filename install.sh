#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_NAME="codex-audio-cue"
TARGET_DIR="${HOME}/.codex/skills/${SKILL_NAME}"
INSTALL_DIR="${HOME}/bin"
SOUND_FILE="/System/Library/Sounds/Glass.aiff"
VOLUME="1.0"
FORCE="0"

usage() {
  cat <<'EOF'
Install the Codex Audio Cue skill and Codex wrapper on macOS.

Usage:
  ./install.sh [options]

Options:
  --sound-file PATH    macOS sound file to use
  --volume VALUE       afplay volume from 0.0 to 1.0
  --install-dir DIR    wrapper install directory, default: $HOME/bin
  --force              overwrite an existing managed wrapper
  -h, --help           show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --sound-file)
      SOUND_FILE="$2"
      shift 2
      ;;
    --volume)
      VOLUME="$2"
      shift 2
      ;;
    --install-dir)
      INSTALL_DIR="$2"
      shift 2
      ;;
    --force)
      FORCE="1"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ "$(uname -s)" != "Darwin" ]]; then
  printf 'This installer currently supports macOS only.\n' >&2
  exit 1
fi

if ! command -v codex >/dev/null 2>&1; then
  printf 'Codex CLI is not installed or not on PATH.\n' >&2
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
  printf 'python3 is required.\n' >&2
  exit 1
fi

mkdir -p "$(dirname "${TARGET_DIR}")"
rm -rf "${TARGET_DIR}.tmp"
cp -R "${SCRIPT_DIR}" "${TARGET_DIR}.tmp"
rm -rf "${TARGET_DIR}.tmp/.git" \
       "${TARGET_DIR}.tmp/.gitignore" \
       "${TARGET_DIR}.tmp/.DS_Store" \
       "${TARGET_DIR}.tmp/.SKILL.md.swp" \
       "${TARGET_DIR}.tmp/scripts/__pycache__"
rm -rf "${TARGET_DIR}"
mv "${TARGET_DIR}.tmp" "${TARGET_DIR}"

INSTALL_CMD=(
  "${TARGET_DIR}/scripts/install_codex_audio_wrapper.sh"
  --install-dir "${INSTALL_DIR}"
  --sound-file "${SOUND_FILE}"
  --volume "${VOLUME}"
)

if [[ "${FORCE}" == "1" ]]; then
  INSTALL_CMD+=(--force)
fi

"${INSTALL_CMD[@]}"

printf '\nInstalled skill to %s\n' "${TARGET_DIR}"
if [[ ":${PATH}:" != *":${INSTALL_DIR}:"* ]]; then
  printf 'Add this line to your shell config and restart your shell:\n'
  printf 'export PATH="%s:$PATH"\n' "${INSTALL_DIR}"
fi

printf 'Recommended env vars:\n'
printf 'export CODEX_AUDIO_CUE_SOUND=%q\n' "${SOUND_FILE}"
printf 'export CODEX_AUDIO_CUE_VOLUME=%q\n' "${VOLUME}"
printf 'export CODEX_AUDIO_CUE_PHASES=final_answer\n'
