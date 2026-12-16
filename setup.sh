#!/usr/bin/env bash
# One-time install: yt-dlp, AutoClip (CLI), faster-whisper + its "small" speech model.
# Needs: Python 3.11+, ffmpeg. Safe to run again.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"
command -v ffmpeg >/dev/null || { echo "Install ffmpeg first."; exit 1; }
[ -d .venv ] || python3 -m venv .venv
.venv/bin/pip install -q -U pip
.venv/bin/pip install -q -U yt-dlp autoclip-mcp faster-whisper
echo "Downloading the speech model (~460 MB, first time only)..."
HF_HUB_DISABLE_XET=1 .venv/bin/python -c "
from faster_whisper import WhisperModel
WhisperModel('small', device='cpu', compute_type='int8', download_root='$HERE/.models')"
chmod +x clip.sh
echo "Ready: yt-dlp $(.venv/bin/yt-dlp --version), $(.venv/bin/autoclip --version)"
