"""Transcribe a video to an .srt file with faster-whisper (runs on CPU, no API key).

Usage: python transcribe.py <video> <out.srt> [model]
"""
import os
import subprocess
import sys

import numpy as np

os.environ.setdefault("HF_HUB_DISABLE_XET", "1")
from faster_whisper import WhisperModel  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))


def ts(sec: float) -> str:
    ms = int(round(sec * 1000))
    h, ms = divmod(ms, 3_600_000)
    m, ms = divmod(ms, 60_000)
    s, ms = divmod(ms, 1000)
    return f"{h:02}:{m:02}:{s:02},{ms:03}"


def main() -> None:
    video, out = sys.argv[1], sys.argv[2]
    size = sys.argv[3] if len(sys.argv) > 3 else os.environ.get("WHISPER_MODEL", "small")
    model = WhisperModel(size, device="cpu", compute_type="int8",
                         download_root=os.path.join(HERE, ".models"))
    # Decode with ffmpeg ourselves: 16 kHz mono float32, what Whisper expects.
    pcm = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", video, "-f", "s16le",
                          "-ac", "1", "-ar", "16000", "-"], check=True, capture_output=True).stdout
    audio = np.frombuffer(pcm, np.int16).astype(np.float32) / 32768.0
    segments, info = model.transcribe(audio, vad_filter=True)
    with open(out, "w", encoding="utf-8") as f:
        for i, seg in enumerate(segments, 1):
            f.write(f"{i}\n{ts(seg.start)} --> {ts(seg.end)}\n{seg.text.strip()}\n\n")
    print(f"transcribed ({info.language}) -> {out}", file=sys.stderr)


if __name__ == "__main__":
    main()
