#!/usr/bin/env python3
import argparse
import json
import os
import signal
import subprocess
import sys
import time
from pathlib import Path


def parse_args():
    parser = argparse.ArgumentParser(
        description="Watch Codex session logs and play a sound for assistant messages."
    )
    parser.add_argument(
        "--sessions-root",
        default=str(Path.home() / ".codex" / "sessions"),
        help="Root directory containing Codex session jsonl files.",
    )
    parser.add_argument(
        "--sound-file",
        default="/System/Library/Sounds/Glass.aiff",
        help="Sound file to play.",
    )
    parser.add_argument(
        "--volume",
        default="0.7",
        help="Playback volume for afplay.",
    )
    parser.add_argument(
        "--player",
        default=os.environ.get("CODEX_AUDIO_CUE_PLAYER", "/usr/bin/afplay"),
        help="Audio player command.",
    )
    parser.add_argument(
        "--phases",
        default="commentary,final_answer",
        help="Comma-separated assistant message phases that trigger a cue.",
    )
    parser.add_argument(
        "--poll-interval",
        type=float,
        default=0.25,
        help="Polling interval in seconds.",
    )
    return parser.parse_args()


def iso_prefix_now():
    return time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime())


def list_session_files(root: Path):
    if not root.exists():
        return []
    return [path for path in root.rglob("*.jsonl") if path.is_file()]


def pick_session_file(root: Path, min_mtime: float):
    candidates = []
    for path in list_session_files(root):
        try:
            stat = path.stat()
        except OSError:
            continue
        if stat.st_mtime >= min_mtime:
            candidates.append((stat.st_mtime, path))
    if not candidates:
        return None
    candidates.sort(key=lambda item: item[0], reverse=True)
    return candidates[0][1]


def play_sound(player: str, sound_file: str, volume: str):
    try:
        if os.path.isfile(sound_file) and os.access(player, os.X_OK):
            subprocess.Popen(
                [player, "--volume", str(volume), sound_file],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            return
    except Exception:
        pass

    try:
        sys.stdout.write("\a")
        sys.stdout.flush()
    except Exception:
        pass


def should_cue(obj: dict, phases: set[str]) -> bool:
    if obj.get("type") != "response_item":
        return False

    payload = obj.get("payload")
    if not isinstance(payload, dict):
        return False
    if payload.get("type") != "message":
        return False
    if payload.get("role") != "assistant":
        return False

    phase = payload.get("phase")
    return phase in phases


def follow_file(path: Path, phases: set[str], player: str, sound_file: str, volume: str, poll_interval: float):
    seen_lines = 0
    with path.open("r", encoding="utf-8", errors="replace") as handle:
        while True:
            line = handle.readline()
            if not line:
                time.sleep(poll_interval)
                continue

            seen_lines += 1
            try:
                obj = json.loads(line)
            except json.JSONDecodeError:
                continue

            timestamp = obj.get("timestamp", "")
            if timestamp and timestamp < iso_prefix_now():
                pass

            if should_cue(obj, phases):
                play_sound(player, sound_file, volume)


def main():
    args = parse_args()
    root = Path(args.sessions_root).expanduser()
    phases = {item.strip() for item in args.phases.split(",") if item.strip()}
    start_time = time.time() - 1.0

    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    signal.signal(signal.SIGINT, lambda *_: sys.exit(0))

    while True:
        session_file = pick_session_file(root, start_time)
        if session_file is None:
            time.sleep(args.poll_interval)
            continue

        try:
            follow_file(
                session_file,
                phases,
                args.player,
                args.sound_file,
                args.volume,
                args.poll_interval,
            )
        except FileNotFoundError:
            time.sleep(args.poll_interval)
        except KeyboardInterrupt:
            return


if __name__ == "__main__":
    main()
