#!/usr/bin/env python3
"""Generate crisp isometric floating island AppIcon and Safari extension icons for Chrono Isle."""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter


def render_icon(size: int = 1024) -> Image.Image:
    s = size
    img = Image.new("RGBA", (s, s), (15, 32, 50, 255))
    draw = ImageDraw.Draw(img)

    # Vertical twilight-to-ocean gradient background
    for y in range(s):
        t = y / max(1, s - 1)
        if t < 0.55:
            u = t / 0.55
            r = int(10 + u * (24 - 10))
            g = int(22 + u * (54 - 22))
            b = int(46 + u * (84 - 46))
        else:
            u = (t - 0.55) / 0.45
            r = int(24 + u * (15 - 24))
            g = int(54 + u * (32 - 54))
            b = int(84 + u * (50 - 84))
        draw.line([(0, y), (s, y)], fill=(r, g, b, 255))

    # Soft amber horizon halo
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([s * 0.14, s * 0.14, s * 0.86, s * 0.80], fill=(245, 158, 11, 68))
    gd.ellipse([s * 0.25, s * 0.22, s * 0.75, s * 0.62], fill=(56, 189, 248, 42))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=s * 0.08))
    img = Image.alpha_composite(img, glow)
    draw = ImageDraw.Draw(img)

    # Twinkling stars
    stars = [
        (0.18, 0.16, 6), (0.82, 0.18, 7), (0.28, 0.10, 4), (0.72, 0.12, 5),
        (0.14, 0.34, 4), (0.87, 0.36, 5), (0.36, 0.22, 3), (0.66, 0.24, 4),
    ]
    for sx, sy, sr in stars:
        cx, cy = int(sx * s), int(sy * s)
        rr = max(1, int(sr * s / 1024))
        draw.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(254, 243, 199, 210))

    # Helper scaling
    def pt(nx: float, ny: float) -> tuple[float, float]:
        return (nx * s, ny * s)

    # Floating underside tapered rock facets (left / right / center keel)
    rock_left = [pt(0.20, 0.57), pt(0.50, 0.72), pt(0.50, 0.88), pt(0.32, 0.74)]
    rock_right = [pt(0.80, 0.57), pt(0.50, 0.72), pt(0.50, 0.88), pt(0.68, 0.74)]
    draw.polygon(rock_left, fill=(71, 85, 105, 255))
    draw.polygon(rock_right, fill=(38, 56, 82, 255))

    # Soil rim band
    soil_left = [pt(0.20, 0.53), pt(0.50, 0.68), pt(0.50, 0.73), pt(0.20, 0.58)]
    soil_right = [pt(0.80, 0.53), pt(0.50, 0.68), pt(0.50, 0.73), pt(0.80, 0.58)]
    draw.polygon(soil_left, fill=(146, 98, 68, 255))
    draw.polygon(soil_right, fill=(104, 68, 48, 255))

    # Top mint grass diamond
    grass_top = [pt(0.50, 0.36), pt(0.80, 0.51), pt(0.50, 0.66), pt(0.20, 0.51)]
    grass_left = [pt(0.20, 0.51), pt(0.50, 0.66), pt(0.50, 0.70), pt(0.20, 0.55)]
    grass_right = [pt(0.80, 0.51), pt(0.50, 0.66), pt(0.50, 0.70), pt(0.80, 0.55)]
    draw.polygon(grass_top, fill=(116, 198, 157, 255))
    draw.polygon(grass_left, fill=(82, 162, 124, 255))
    draw.polygon(grass_right, fill=(52, 120, 96, 255))

    # Glowing underside crystal
    crystal_l = [pt(0.46, 0.82), pt(0.50, 0.86), pt(0.50, 0.93)]
    crystal_r = [pt(0.54, 0.82), pt(0.50, 0.86), pt(0.50, 0.93)]
    draw.polygon(crystal_l, fill=(125, 211, 252, 255))
    draw.polygon(crystal_r, fill=(56, 189, 248, 255))

    # Waterfall pouring off front-right edge
    wf = [pt(0.65, 0.59), pt(0.72, 0.555), pt(0.72, 0.84), pt(0.65, 0.87)]
    draw.polygon(wf, fill=(125, 211, 252, 210))

    # Lighthouse beacon glow rays
    beam = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    bd = ImageDraw.Draw(beam)
    bd.polygon([pt(0.50, 0.255), pt(0.95, 0.14), pt(0.95, 0.34)], fill=(254, 240, 138, 105))
    bd.polygon([pt(0.50, 0.255), pt(0.05, 0.16), pt(0.05, 0.34)], fill=(254, 240, 138, 95))
    beam = beam.filter(ImageFilter.GaussianBlur(radius=s * 0.015))
    img = Image.alpha_composite(img, beam)
    draw = ImageDraw.Draw(img)

    # Lighthouse plinth & striped tower
    draw.polygon([pt(0.43, 0.50), pt(0.50, 0.535), pt(0.57, 0.50), pt(0.50, 0.465)], fill=(203, 213, 225, 255))
    draw.polygon([pt(0.445, 0.495), pt(0.555, 0.495), pt(0.545, 0.41), pt(0.455, 0.41)], fill=(248, 250, 252, 255))
    draw.polygon([pt(0.455, 0.41), pt(0.545, 0.41), pt(0.538, 0.34), pt(0.462, 0.34)], fill=(225, 29, 72, 255))
    draw.polygon([pt(0.462, 0.34), pt(0.538, 0.34), pt(0.532, 0.285), pt(0.468, 0.285)], fill=(248, 250, 252, 255))
    # Right-side shadow tint on tower
    draw.polygon([pt(0.50, 0.495), pt(0.555, 0.495), pt(0.532, 0.285), pt(0.50, 0.285)], fill=(15, 32, 50, 38))

    # Gallery deck & glowing lantern room
    draw.rounded_rectangle([s * 0.445, s * 0.272, s * 0.555, s * 0.292], radius=max(1, s // 140), fill=(51, 65, 85, 255))
    draw.rectangle([s * 0.468, s * 0.228, s * 0.532, s * 0.275], fill=(254, 240, 138, 255))
    # Roof cap
    draw.polygon([pt(0.452, 0.232), pt(0.548, 0.232), pt(0.50, 0.165)], fill=(190, 18, 60, 255))

    # Tiny sakura tree on left side
    draw.rectangle([s * 0.335, s * 0.46, s * 0.355, s * 0.525], fill=(120, 74, 52, 255))
    draw.ellipse([s * 0.285, s * 0.385, s * 0.405, s * 0.49], fill=(249, 168, 212, 255))
    draw.ellipse([s * 0.30, s * 0.395, s * 0.37, s * 0.455], fill=(252, 207, 232, 255))

    # Subtle golden ring frame hint
    draw.ellipse([s * 0.62, s * 0.45, s * 0.66, s * 0.49], fill=(251, 191, 36, 255))
    draw.rectangle([s * 0.635, s * 0.49, s * 0.645, s * 0.51], fill=(120, 74, 52, 255))

    return img


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    app_icon_path = root / "ChronoIsle" / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"
    app_icon_path.parent.mkdir(parents=True, exist_ok=True)
    master = render_icon(1024)
    master.convert("RGB").save(app_icon_path, "PNG", optimize=True)
    print(f"Generated {app_icon_path}")

    safari_dir = root / "ChronoIsleSafariExtension" / "Resources"
    safari_dir.mkdir(parents=True, exist_ok=True)
    for sz in (48, 96, 128):
        out = safari_dir / f"icon-{sz}.png"
        master.resize((sz, sz), Image.Resampling.LANCZOS).save(out, "PNG", optimize=True)
        print(f"Generated {out}")


if __name__ == "__main__":
    main()
