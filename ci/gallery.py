"""Build a standalone visual comparison from the matrix artifacts."""

import base64
import csv
import os
import re
import sys
from pathlib import Path


IMAGES = {
    "Robot scanner": "stress-scan",
    "Scanner after rotation": "stress-rotated",
    "Robot": "robot-initial",
    "2D": "example_diagram_2d",
    "3D": "example_diagram_3d",
    "Stereo sphere": "example_diagram_stereo_sphere",
    "Arrows": "arrows",
    "Near-square": "probe-near-square",
    "Manual camera": "view-manual",
}


def release(folder):
    name = folder.name.removeprefix("graphics-")
    version = folder / "release.txt"
    if version.exists():
        name = version.read_text(encoding="utf-8-sig").strip()
    label = name if re.fullmatch(r"R\d{4}[ab]", name) else "Unknown"
    return label + (" (latest)" if folder.name == "graphics-latest" else "")


def peak(path):
    if not path.exists():
        return "Missing"
    with path.open(encoding="utf-8-sig") as f:
        values = [float(row[key]) for row in csv.DictReader(f) for key in ("TopPx", "BottomPx")]
    return f"{max(values):.2f} px" if values and all(v >= 0 for v in values) else "Missing"


def panel(folder, stem):
    path = folder / (stem + ".png")
    if not path.exists():
        return "<p>Image unavailable</p>"
    data = base64.b64encode(path.read_bytes()).decode("ascii")
    return f'<img tabindex="0" alt="{stem} on {release(folder)}" src="data:image/png;base64,{data}">'


def main(root):
    folders = sorted(f for f in root.glob("graphics-*") if f.is_dir())
    if not folders:
        raise SystemExit("No graphics artifacts downloaded")
    summary = ["| MATLAB | Max resize error | Max view error |", "| --- | ---: | ---: |"]
    for f in folders:
        summary.append(f"| {release(f)} | {peak(f/'alignment.csv')} | {peak(f/'views.csv')} |")
    if os.getenv("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf8") as file:
            print(*summary, "", sep="\n", file=file)

    html = ['''<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>MATLAB graphics comparison</title>
<style>
body{margin:0 auto;max-width:1700px;padding:2vw;background:#eef2f6;color:#132d43;font:16px system-ui}
h1{letter-spacing:-.04em}nav{display:flex;flex-wrap:wrap;gap:1rem;margin:1.5em 0}
a{color:#006575;text-underline-offset:4px}section{display:flex;gap:14px;overflow:auto}
figure{flex:1 0 min(310px,85vw);max-width:900px;margin:0;background:white;border-radius:8px}
figcaption{font-weight:600;border-bottom:1px solid #ddd}figcaption,p{padding:12px}
img{width:100%;display:block;cursor:zoom-in}img:focus{width:auto;max-width:none;cursor:zoom-out}
figure:focus-within{flex:none;max-width:none}
</style><h1>MATLAB graphics comparison</h1>
Scroll across a row to compare releases. Click a plot to inspect it at full size.
<nav>''']
    for label, stem in IMAGES.items():
        html.append(f'<a href="#{stem}">{label}</a>')
    html.append("</nav>")
    for label, stem in IMAGES.items():
        html.append(f'<h2 id="{stem}">{label}</h2><section>')
        for folder in folders:
            image = panel(folder, stem)
            html.append(f"<figure><figcaption>{release(folder)}</figcaption>{image}</figure>")
        html.append("</section>")
    Path("comparison.html").write_text("\n".join(html) + "</html>", encoding="utf8")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
