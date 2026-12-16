#!/usr/bin/env bash
# Turn a long video into vertical 9:16 clips with burned-in subtitles.
#
#   Step 1 (prepare):  ./clip.sh <video-url-or-file>
#       downloads (yt-dlp) -> subtitles (faster-whisper) -> loads into AutoClip
#       prints a PROJECT id and the transcript, so the best moments can be picked
#   Step 2 (render):   ./clip.sh render <PROJECT> <plan.json>
#       cuts, crops to 9:16, burns subtitles, writes output/<date>/<clip>/<platform>/
#
# Only use videos you own or that allow reuse.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
PY="$HERE/.venv/bin/python"
AC="$HERE/.venv/bin/autoclip"
export AUTOCLIP_DATA_DIR="$HERE/.autoclip-data"
export HF_HUB_DISABLE_XET=1
[ -f "$HERE/.env" ] && set -a && . "$HERE/.env" && set +a

die() { echo "ERROR: $*" >&2; exit 1; }
[ -x "$AC" ] || die "AutoClip is not installed. Run ./setup.sh first."

if [ "${1:-}" = "render" ]; then
  PROJECT="${2:?usage: ./clip.sh render <PROJECT> <plan.json>}"
  PLAN="${3:?usage: ./clip.sh render <PROJECT> <plan.json>}"
  OUT="$HERE/output/$(date +%F)"
  mkdir -p "$OUT" "$HERE/work"
  echo "==> Rendering clips (this takes ~30 s per clip per platform)..."
  "$AC" render "$PROJECT" --plan "$PLAN" > "$HERE/work/$PROJECT.render.json" \
    || die "AutoClip render failed. See the message above."
  "$PY" "$HERE/collect.py" "$HERE/work/$PROJECT.render.json" "$OUT"
  echo "==> Done. Clips are in $OUT"
  exit 0
fi

SRC="${1:?usage: ./clip.sh <video-url-or-file>   |   ./clip.sh render <PROJECT> <plan.json>}"
mkdir -p "$HERE/work"

if [[ "$SRC" =~ ^https?:// ]]; then
  echo "==> Downloading with yt-dlp..."
  "$HERE/.venv/bin/yt-dlp" -f "bv*+ba/b" --merge-output-format mp4 --no-playlist \
    -o "$HERE/work/%(id)s.%(ext)s" --print after_move:filepath "$SRC" > "$HERE/work/.last_download" \
    || die "Download failed (in the cloud, YouTube is blocked: upload the file instead)."
  VIDEO="$(tail -n 1 "$HERE/work/.last_download")"
else
  [ -f "$SRC" ] || die "File not found: $SRC"
  VIDEO="$(cd "$(dirname "$SRC")" && pwd)/$(basename "$SRC")"
fi

NAME="$(basename "${VIDEO%.*}")"
SRT="$HERE/work/$NAME.srt"
echo "==> Making subtitles (about 1/3 of the video's length on this CPU)..."
"$PY" "$HERE/transcribe.py" "$VIDEO" "$SRT" || die "Transcription failed."

echo "==> Loading into AutoClip..."
"$AC" ingest "$VIDEO" --srt "$SRT" --name "$NAME" > "$HERE/work/$NAME.ingest.json" \
  || die "AutoClip ingest failed."
PROJECT="$("$PY" -c 'import json,sys;print(json.load(open(sys.argv[1]))["project_id"])' "$HERE/work/$NAME.ingest.json")"

echo
echo "PROJECT:    $PROJECT"
echo "TRANSCRIPT: $SRT"
echo "Next: pick the moments into a plan.json (see plan.example.json), then run"
echo "  ./clip.sh render $PROJECT plan.json"
