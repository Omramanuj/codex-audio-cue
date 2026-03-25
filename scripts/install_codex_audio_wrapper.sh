#!/usr/bin/env bash
set -euo pipefail

DEFAULT_SOUND="/System/Library/Sounds/Glass.aiff"
DEFAULT_VOLUME="0.7"
WATCHER_SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/watch_codex_responses.py"

usage() {
  cat <<'EOF'
Install a Codex CLI wrapper that plays a short macOS sound after Codex exits.

Usage:
  install_codex_audio_wrapper.sh [options]

Options:
  --install-dir DIR    Directory that will receive the wrapper named "codex"
  --real-codex PATH    Real Codex binary to delegate to
  --sound-file PATH    Sound file to play after Codex exits
  --volume VALUE       afplay volume from 0.0 to 1.0
  --play-on-failure    Also play the cue when Codex exits non-zero
  --force              Overwrite an existing managed wrapper
  -h, --help           Show this help
EOF
}

pick_install_dir() {
  if [[ -d "${HOME}/bin" || ":${PATH}:" == *":${HOME}/bin:"* ]]; then
    printf '%s\n' "${HOME}/bin"
    return
  fi

  printf '%s\n' "${HOME}/.local/bin"
}

resolve_real_codex() {
  local wrapper_path="$1"
  local candidate

  while IFS= read -r candidate; do
    [[ -z "${candidate}" ]] && continue
    if [[ "${candidate}" != "${wrapper_path}" ]]; then
      printf '%s\n' "${candidate}"
      return
    fi
  done < <(which -a codex 2>/dev/null || true)

  return 1
}

assert_managed_or_missing() {
  local wrapper_path="$1"
  local force="$2"

  if [[ ! -e "${wrapper_path}" ]]; then
    return
  fi

  if grep -q 'CODEX_AUDIO_CUE_WRAPPER_SIGNATURE=v1' "${wrapper_path}" 2>/dev/null; then
    if [[ "${force}" == "1" ]]; then
      return
    fi
    printf 'Managed wrapper already exists at %s. Re-run with --force to overwrite it.\n' "${wrapper_path}" >&2
    exit 1
  fi

  printf 'Refusing to overwrite non-managed file at %s\n' "${wrapper_path}" >&2
  exit 1
}

install_dir="$(pick_install_dir)"
real_codex=""
sound_file="${DEFAULT_SOUND}"
volume="${DEFAULT_VOLUME}"
play_on_failure="0"
force="0"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --install-dir)
      install_dir="$2"
      shift 2
      ;;
    --real-codex)
      real_codex="$2"
      shift 2
      ;;
    --sound-file)
      sound_file="$2"
      shift 2
      ;;
    --volume)
      volume="$2"
      shift 2
      ;;
    --play-on-failure)
      play_on_failure="1"
      shift
      ;;
    --force)
      force="1"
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

wrapper_path="${install_dir}/codex"
mkdir -p "${install_dir}"

if [[ -z "${real_codex}" ]]; then
  if ! real_codex="$(resolve_real_codex "${wrapper_path}")"; then
    printf 'Unable to locate the real Codex binary. Pass --real-codex PATH.\n' >&2
    exit 1
  fi
fi

if [[ ! -x "${real_codex}" ]]; then
  printf 'Real Codex binary is not executable: %s\n' "${real_codex}" >&2
  exit 1
fi

if [[ "${real_codex}" == "${wrapper_path}" ]]; then
  printf 'Install directory would shadow the same Codex binary path. Choose a different --install-dir.\n' >&2
  exit 1
fi

assert_managed_or_missing "${wrapper_path}" "${force}"

cat > "${wrapper_path}" <<EOF
#!/usr/bin/env bash
set -uo pipefail

# CODEX_AUDIO_CUE_WRAPPER_SIGNATURE=v1
REAL_CODEX='${real_codex}'
DEFAULT_SOUND='${sound_file}'
DEFAULT_VOLUME='${volume}'
DEFAULT_PLAY_ON_FAILURE='${play_on_failure}'
WATCHER_SCRIPT='${WATCHER_SCRIPT}'
WATCHER_PID=""

play_cue() {
  if [[ "\${CODEX_AUDIO_CUE_ENABLED:-1}" != "1" ]]; then
    return
  fi

  local sound="\${CODEX_AUDIO_CUE_SOUND:-\${DEFAULT_SOUND}}"
  local volume="\${CODEX_AUDIO_CUE_VOLUME:-\${DEFAULT_VOLUME}}"
  local player="\${CODEX_AUDIO_CUE_PLAYER:-/usr/bin/afplay}"

  if [[ -x "\${player}" && -f "\${sound}" ]]; then
    ("\${player}" --volume "\${volume}" "\${sound}" >/dev/null 2>&1 &) || true
    return
  fi

  printf '\a' || true
}

start_message_watcher() {
  if [[ "\${CODEX_AUDIO_CUE_ENABLED:-1}" != "1" ]]; then
    return
  fi

  if [[ "\${CODEX_AUDIO_CUE_MESSAGE_WATCHER:-1}" != "1" ]]; then
    return
  fi

  if ! command -v python3 >/dev/null 2>&1; then
    return
  fi

  if [[ ! -f "\${WATCHER_SCRIPT}" ]]; then
    return
  fi

  local sound="\${CODEX_AUDIO_CUE_SOUND:-\${DEFAULT_SOUND}}"
  local volume="\${CODEX_AUDIO_CUE_VOLUME:-\${DEFAULT_VOLUME}}"
  local phases="\${CODEX_AUDIO_CUE_PHASES:-commentary,final_answer}"
  local player="\${CODEX_AUDIO_CUE_PLAYER:-/usr/bin/afplay}"

  python3 "\${WATCHER_SCRIPT}" \
    --sound-file "\${sound}" \
    --volume "\${volume}" \
    --player "\${player}" \
    --phases "\${phases}" \
    >/dev/null 2>&1 &
  WATCHER_PID=\$!
}

cleanup_watcher() {
  if [[ -n "\${WATCHER_PID}" ]]; then
    kill "\${WATCHER_PID}" >/dev/null 2>&1 || true
    wait "\${WATCHER_PID}" 2>/dev/null || true
  fi
}

trap cleanup_watcher EXIT
start_message_watcher

"\${REAL_CODEX}" "\$@"
status=\$?

if [[ -z "\${WATCHER_PID}" && ( "\${status}" -eq 0 || "\${CODEX_AUDIO_CUE_ON_FAILURE:-\${DEFAULT_PLAY_ON_FAILURE}}" == "1" ) ]]; then
  play_cue
fi

if [[ "\${CODEX_AUDIO_CUE_SESSION_END:-0}" == "1" && ( "\${status}" -eq 0 || "\${CODEX_AUDIO_CUE_ON_FAILURE:-\${DEFAULT_PLAY_ON_FAILURE}}" == "1" ) ]]; then
  play_cue
fi

exit "\${status}"
EOF

chmod +x "${wrapper_path}"

printf 'Installed managed Codex wrapper at %s\n' "${wrapper_path}"
printf 'Real Codex binary: %s\n' "${real_codex}"
printf 'Default sound: %s\n' "${sound_file}"

if [[ ":${PATH}:" != *":${install_dir}:"* ]]; then
  printf 'Add this to your shell config so the wrapper is found first:\n' >&2
  printf 'export PATH="%s:$PATH"\n' "${install_dir}" >&2
fi
