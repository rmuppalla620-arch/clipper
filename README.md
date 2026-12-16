# clipper

Long video → vertical 9:16 clips with burned-in subtitles, a cover and a caption for TikTok, YouTube Shorts and Instagram Reels.

```bash
./setup.sh                                  # once: installs yt-dlp, AutoClip, the speech model
./clip.sh <video-url-or-file>               # download + subtitles; prints a PROJECT id and transcript
./clip.sh render <PROJECT> plan.json        # cut the moments in plan.json -> output/<date>/
```

`plan.json` lists the moments to cut (start/end in seconds, title, hook, caption, tags). See `plan.example.json`.
In a Claude session, just say "clip this video" and Claude reads the transcript and writes the plan.

Each clip lands in `output/<date>/<clip>/<platform>/` as `clip.mp4`, `cover.jpg` and `post.txt` (title, caption, hashtags).

Notes
- Only clip videos you own or that allow reuse.
- Nothing is posted automatically. Upload the clips yourself, or schedule them in Postiz on your own computer.
- In a Claude cloud session, YouTube links don't download: upload the video file instead.
- Built on: yt-dlp, AutoClip (zhouxiaoka/autoclip, `autoclip ingest`/`render`, no AI key needed) and faster-whisper.
