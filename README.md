# Codex Audio Cue

Add a short sound to local Codex CLI usage on macOS.

This project installs:

- a Codex skill at `~/.codex/skills/codex-audio-cue`
- a `codex` wrapper in `~/bin`
- a small watcher that listens to Codex local session logs and plays a sound when assistant messages are written

## What It Does

- Works with local `codex` terminal usage
- Plays a macOS sound such as `Glass.aiff` or `Pop.aiff`
- Can trigger on `final_answer` only, or on both `commentary` and `final_answer`

## Limitation

This is a best-effort workaround, not an official Codex hook.

It currently works by watching Codex's local session JSONL logs under `~/.codex/sessions/`. If Codex changes that log format in a future release, this project may need an update.

## Requirements

- macOS
- Codex CLI installed and available on `PATH`
- `python3`
- `afplay`

## Install

Clone the repo and run:

```bash
./install.sh --sound-file /System/Library/Sounds/Glass.aiff --volume 1.0 --force
```

If `~/bin` is not already ahead of the real Codex binary, add this to your shell config:

```bash
export PATH="$HOME/bin:$PATH"
```

Then restart your shell.

## Verify

Check that the wrapper is first:

```bash
which codex
```

Expected:

```bash
/Users/your-name/bin/codex
```

Run Codex normally:

```bash
codex
```

## Useful Settings

Use `Glass` at full volume:

```bash
export CODEX_AUDIO_CUE_SOUND=/System/Library/Sounds/Glass.aiff
export CODEX_AUDIO_CUE_VOLUME=1.0
```

Only chime for final answers:

```bash
export CODEX_AUDIO_CUE_PHASES=final_answer
```

Chime for progress updates too:

```bash
export CODEX_AUDIO_CUE_PHASES=commentary,final_answer
```

## Uninstall

```bash
~/.codex/skills/codex-audio-cue/scripts/uninstall_codex_audio_wrapper.sh "$HOME/bin"
rm -rf ~/.codex/skills/codex-audio-cue
```

## Repo Layout

```text
codex-audio-cue/
  README.md
  SKILL.md
  install.sh
  agents/
    openai.yaml
  scripts/
    install_codex_audio_wrapper.sh
    preview_cue.sh
    uninstall_codex_audio_wrapper.sh
    watch_codex_responses.py
```
