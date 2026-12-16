#!/usr/bin/env python3
"""Generate an opaque 1024x1024 RGB PNG app icon for LearnLoop."""

import math
import os
from PIL import Image, ImageDraw

SIZE = 1024
OUT_PATH = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "LearnLoop",
    "Assets.xcassets",
    "AppIcon.appiconset",
    "AppIcon.png",
)


def lerp(a: float, b: float, t: float) -> int:
    return int(round(a + (b - a) * t))


def main() -> None:
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    img = Image.new("RGB", (SIZE, SIZE))
    pixels = img.load()

    # Smooth diagonal gradient from deep indigo (#1E3A8A) to bright royal blue (#2563EB) to teal (#0EA5E9)
    c1 = (29, 53, 135)
    c2 = (37, 99, 235)
    c3 = (14, 165, 233)

    for y in range(SIZE):
        for x in range(SIZE):
            t = (x * 0.45 + y * 0.55) / SIZE
            if t < 0.6:
                u = t / 0.6
                r, g, b = lerp(c1[0], c2[0], u), lerp(c1[1], c2[1], u), lerp(c1[2], c2[2], u)
            else:
                u = (t - 0.6) / 0.4
                r, g, b = lerp(c2[0], c3[0], u), lerp(c2[1], c3[1], u), lerp(c2[2], c3[2], u)
            pixels[x, y] = (r, g, b)

    draw = ImageDraw.Draw(img, "RGBA")

    # Subtle math notebook grid lines
    grid_step = 96
    for pos in range(64, SIZE, grid_step):
        draw.line([(pos, 0), (pos, SIZE)], fill=(255, 255, 255, 18), width=2)
        draw.line([(0, pos), (SIZE, pos)], fill=(255, 255, 255, 18), width=2)

    # Soft translucent center glow
    cx, cy = SIZE // 2, SIZE // 2 - 20
    for rad, alpha in [(360, 14), (290, 20), (220, 26)]:
        draw.ellipse(
            [cx - rad, cy - rad, cx + rad, cy + rad],
            fill=(255, 255, 255, alpha),
        )

    # Draw a bold LearnLoop infinity / figure-eight curve (lemniscate of Bernoulli)
    points = []
    scale = 275.0
    steps = 360
    for i in range(steps + 1):
        theta = (2.0 * math.pi * i) / steps
        denom = 1.0 + math.sin(theta) ** 2
        px = cx + (scale * math.cos(theta)) / denom
        py = cy + (scale * math.sin(theta) * math.cos(theta)) / denom
        points.append((px, py))

    # Outer shadow stroke
    shadow_pts = [(x, y + 12) for (x, y) in points]
    for i in range(len(shadow_pts) - 1):
        draw.line([shadow_pts[i], shadow_pts[i + 1]], fill=(15, 23, 42, 70), width=58)
    for (x, y) in shadow_pts[::8]:
        r = 28
        draw.ellipse([x - r, y - r, x + r, y + r], fill=(15, 23, 42, 40))

    # Crisp white loop
    for i in range(len(points) - 1):
        draw.line([points[i], points[i + 1]], fill=(255, 255, 255, 255), width=54)
    for (x, y) in points[::4]:
        r = 27
        draw.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, 255))

    # Accent golden-amber nodes inside the two loops (symbolizing Step 1 -> Step 2 -> Mastery)
    left_center = (cx - 172, cy)
    right_center = (cx + 172, cy)
    for (nx, ny), color in [
        (left_center, (251, 191, 36, 255)),
        (right_center, (52, 211, 153, 255)),
    ]:
        r = 40
        draw.ellipse([nx - r, ny - r, nx + r, ny + r], fill=color)
        inner = 16
        draw.ellipse([nx - inner, ny - inner, nx + inner, ny + inner], fill=(255, 255, 255, 230))

    # Draw a crisp '+' and '=' math accent in top/bottom subtle badge
    # Bottom pill badge
    pill_w, pill_h = 340, 84
    px0, py0 = cx - pill_w // 2, SIZE - 175
    draw.rounded_rectangle(
        [px0, py0, px0 + pill_w, py0 + pill_h],
        radius=42,
        fill=(15, 23, 42, 110),
        outline=(255, 255, 255, 90),
        width=3,
    )

    # Geometric "DSE 2->3" simple vector marks inside pill: "2" dot arrow "3" / math plus-minus
    # Keep it clean with 3 ascending mastery bars + check arrow inside the pill
    bar_x = px0 + 68
    bar_y_base = py0 + pill_h - 20
    for idx, bh in enumerate([20, 34, 48]):
        bx = bar_x + idx * 34
        color = (251, 191, 36, 255) if idx < 2 else (52, 211, 153, 255)
        draw.rounded_rectangle([bx, bar_y_base - bh, bx + 20, bar_y_base], radius=6, fill=color)

    # Simple geometric checkmark on the right of the bars
    chk_x, chk_y = bar_x + 145, py0 + 44
    draw.line(
        [(chk_x - 16, chk_y), (chk_x - 2, chk_y + 14), (chk_x + 26, chk_y - 16)],
        fill=(255, 255, 255, 255),
        width=10,
    )

    # Flatten to opaque RGB before saving
    rgb_img = img.convert("RGB")
    rgb_img.save(OUT_PATH, format="PNG", optimize=True)
    print(f"Generated {OUT_PATH}: size={rgb_img.size}, mode={rgb_img.mode}")


if __name__ == "__main__":
    main()
