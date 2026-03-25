---
name: codex-audio-cue
description: Install and maintain a macOS wrapper around the Codex CLI that plays a short sound when a `codex` command finishes, and explain the current limitation that Codex does not expose a stable post-response hook for every assistant turn. Use when the user wants audible Codex feedback, a `codex` wrapper earlier in PATH, a different short chime, or cleanup of a previously installed audio wrapper.
---

# Codex Audio Cue

## Overview

Use this skill to install a safe shell wrapper named `codex` that delegates to the real Codex binary and plays a short macOS sound. Prefer the bundled log-watcher mode for interactive Codex sessions: it monitors Codex's local session JSONL files and plays the cue when assistant messages are written. Treat this as a best-effort workaround, not an official Codex hook.

## Reality Check

State this constraint up front:

- Current Codex CLI builds expose a `codex_hooks` feature flag, but it is not enabled by default and there is no stable, documented post-turn hook to rely on.
- The stable implementation is a PATH wrapper plus an external watcher that reads Codex's local session log stream while Codex is running.
- This gives per-message cues in many local terminal sessions, but it still depends on Codex's current session log format and should be described as best-effort.

## Workflow

1. Confirm the machine is macOS and that `/usr/bin/afplay` exists.
2. Preview the sound if the user wants a choice:
   - Built-in options live in `/System/Library/Sounds/`.
   - Use `scripts/preview_cue.sh` with a selected `.aiff` file.
3. Install the wrapper with `scripts/install_codex_audio_wrapper.sh`.
4. Prefer an install directory already on PATH:
   - Use `$HOME/bin` if it exists or is already on PATH.
   - Otherwise use `$HOME/.local/bin`.
5. Validate with a lightweight command such as `codex --version` for PATH resolution, then run an interactive Codex session and confirm the cue fires on assistant messages.
6. If the user wants removal, run `scripts/uninstall_codex_audio_wrapper.sh`.

## Commands

Preview the default cue:

```bash
scripts/preview_cue.sh
```

Install the wrapper:

```bash
scripts/install_codex_audio_wrapper.sh
```

Install with a different sound:

```bash
scripts/install_codex_audio_wrapper.sh \
  --sound-file /System/Library/Sounds/Pop.aiff \
  --volume 0.8
```

Install into a specific directory:

```bash
scripts/install_codex_audio_wrapper.sh \
  --install-dir "$HOME/bin"
```

Remove the wrapper:

```bash
scripts/uninstall_codex_audio_wrapper.sh
```

## Bundled Scripts

`scripts/install_codex_audio_wrapper.sh`

- Resolve the real Codex binary without overwriting it.
- Write a wrapper named `codex` into the chosen install directory.
- Preserve the real Codex exit code.
- Start `scripts/watch_codex_responses.py` in the background when possible.
- Fall back to an end-of-session cue if the watcher cannot start.
- Respect these environment overrides in the generated wrapper:
  - `CODEX_AUDIO_CUE_ENABLED=0` disables sound.
  - `CODEX_AUDIO_CUE_SOUND=/path/to/file.aiff` changes the sound.
  - `CODEX_AUDIO_CUE_VOLUME=0.0-1.0` changes playback volume.
  - `CODEX_AUDIO_CUE_PLAYER=/custom/player` overrides `/usr/bin/afplay`.
  - `CODEX_AUDIO_CUE_ON_FAILURE=1` also plays the cue on non-zero exit.
  - `CODEX_AUDIO_CUE_MESSAGE_WATCHER=0` disables the per-message watcher.
  - `CODEX_AUDIO_CUE_PHASES=commentary,final_answer` selects which assistant message phases trigger audio.
  - `CODEX_AUDIO_CUE_SESSION_END=1` also plays a cue when the `codex` process exits.

`scripts/preview_cue.sh`

- Play a selected sound immediately so the user can choose a tone before installation.

`scripts/watch_codex_responses.py`

- Watch the newest active Codex session JSONL file under `~/.codex/sessions/`.
- Parse assistant `response_item` messages and play the cue for matching phases.
- Stay external to Codex itself; do not claim this is a native plugin or supported hook.

`scripts/uninstall_codex_audio_wrapper.sh`

- Remove only wrappers created by this skill.
- Refuse to delete a non-managed `codex` file.

## Implementation Notes

- Do not replace the real binary in place.
- Do not write to a directory that is not ahead of the real Codex path without warning the user.
- Keep the wrapper POSIX-shell friendly enough for common macOS shells, but Bash is acceptable for the installer scripts.
- Fall back to a terminal bell if `afplay` is unavailable or the selected sound file is missing.
- Keep the instructions concise and action-oriented. The skill exists to install and manage the wrapper, not to reverse-engineer Codex internals.
