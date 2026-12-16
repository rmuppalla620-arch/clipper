"""Copy AutoClip's rendered clips into output/<date>/<clip>/ with title + caption files.

Usage: python collect.py <render.json> <output_dir>
"""
import json
import shutil
import sys
from pathlib import Path


def main() -> None:
    data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    out = Path(sys.argv[2])
    items = data.get("outputs") or data.get("results") or []
    if not items:
        # Fall back to any list of dicts carrying a video_path.
        items = [v for v in data.values() if isinstance(v, list)]
        items = [i for lst in items for i in lst if isinstance(i, dict) and i.get("video_path")]
    for it in items:
        folder = out / f"{it['clip_id']}" / it["platform"]
        folder.mkdir(parents=True, exist_ok=True)
        shutil.copy2(it["video_path"], folder / "clip.mp4")
        if it.get("cover_path"):
            shutil.copy2(it["cover_path"], folder / "cover.jpg")
        post = it.get("post") or {}
        tags = " ".join("#" + t.lstrip("#") for t in post.get("tags", []))
        (folder / "post.txt").write_text(
            f"TITLE: {post.get('title', it.get('title', ''))}\n\n"
            f"CAPTION:\n{post.get('caption', '')}\n\n{tags}\n", encoding="utf-8")
        print(folder)


if __name__ == "__main__":
    main()
