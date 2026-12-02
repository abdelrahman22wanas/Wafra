#!/usr/bin/env python3
"""Generate the Android launcher and adaptive icons from assets/logo.

Run from the repository root:

    python tool/generate_launcher_icons.py

Requires Pillow and resvg-py (``pip install pillow resvg-py``).

The mark is the bundled ``wafra_mark.svg`` pin, redrawn white on the Pine
brand square. The capsule and check keep their Signal green so the icon still
matches the in-app logo.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image
import resvg_py

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "android" / "app" / "src" / "main" / "res"

PINE = "#0E4D45"
SIGNAL = "#1FB37A"
ON_SIGNAL = "#04261A"

PIN_PATH = (
    "M60 4C30 4 8 26 8 54c0 36 40 76 52 84 12-8 52-48 52-84"
    "C112 26 90 4 60 4Z"
)
CAPSULE_RIGHT = "M60 38h14a16 16 0 0 1 0 32H60Z"
CHECK_PATH = (
    "M87.5 104l4.5 4.5 8-9"
)


def _pin(scale: float, x: float, y: float, pin_fill: str) -> str:
    return f"""
  <g transform="translate({x:.2f} {y:.2f}) scale({scale})">
    <path d="{PIN_PATH}" fill="{pin_fill}"/>
    <g transform="rotate(-40 60 54)">
      <rect x="30" y="38" width="60" height="32" rx="16" fill="{PINE}"/>
      <path d="{CAPSULE_RIGHT}" fill="{SIGNAL}"/>
    </g>
    <circle cx="94" cy="104" r="14" fill="{SIGNAL}"
            stroke="#FFFFFF" stroke-width="4"/>
    <path d="{CHECK_PATH}" fill="none" stroke="{ON_SIGNAL}"
          stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
  </g>"""


def _svg(background: str, scale: float) -> str:
    width = 120 * scale
    height = 140 * scale
    x = (1024 - width) / 2
    y = (1024 - height) / 2
    return f"""<svg xmlns="http://www.w3.org/2000/svg"
     width="1024" height="1024" viewBox="0 0 1024 1024">
  {background}
  {_pin(scale, x, y, "#FFFFFF")}
</svg>"""


def render(svg: str, size: int) -> Image.Image:
    png = resvg_py.svg_to_bytes(svg_string=svg, width=1024, height=1024)
    image = Image.open(__import__("io").BytesIO(bytes(png))).convert("RGBA")
    return image.resize((size, size), Image.LANCZOS)


def write(image: Image.Image, folder: str, name: str) -> None:
    target = RES / folder
    target.mkdir(parents=True, exist_ok=True)
    image.save(target / name, optimize=True)


def main() -> None:
    rounded = (
        f'<rect x="0" y="0" width="1024" height="1024" rx="200" fill="{PINE}"/>'
    )
    circle = f'<circle cx="512" cy="512" r="512" fill="{PINE}"/>'

    # Legacy icons: the pin can use most of the canvas.
    legacy = _svg(rounded, 5.4)
    round_icon = _svg(circle, 5.0)

    # Adaptive foreground: keep the mark inside the 66/108 safe zone.
    adaptive = _svg("", 4.2)

    densities = {
        "mdpi": 1.0,
        "hdpi": 1.5,
        "xhdpi": 2.0,
        "xxhdpi": 3.0,
        "xxxhdpi": 4.0,
    }

    for folder, factor in densities.items():
        write(render(legacy, round(48 * factor)), f"mipmap-{folder}",
              "ic_launcher.png")
        write(render(round_icon, round(48 * factor)), f"mipmap-{folder}",
              "ic_launcher_round.png")
        write(render(adaptive, round(108 * factor)), f"mipmap-{folder}",
              "ic_launcher_foreground.png")

    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    adaptive_xml = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
"""
    (anydpi / "ic_launcher.xml").write_text(adaptive_xml, encoding="utf-8")
    (anydpi / "ic_launcher_round.xml").write_text(adaptive_xml, encoding="utf-8")

    values = RES / "values"
    values.mkdir(parents=True, exist_ok=True)
    (values / "colors.xml").write_text(
        """<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#0E4D45</color>
</resources>
""",
        encoding="utf-8",
    )

    print("Wrote legacy, round and adaptive launcher icons.")


if __name__ == "__main__":
    main()
