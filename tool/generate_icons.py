"""Generate the web app icons (flutter_app/web). Needs Pillow and DejaVu fonts."""

import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WEB = os.path.join(ROOT, "flutter_app", "web")
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

BG = (30, 90, 168)
FG = (255, 255, 255)
ACCENT = (255, 214, 102)


def draw_icon(size, maskable):
    scale = 4  # draw large, then downsample for smooth edges
    s = size * scale
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    if maskable:
        d.rectangle([0, 0, s, s], fill=BG)
        content = 0.62  # keep inside the maskable safe zone
    else:
        d.rounded_rectangle([0, 0, s - 1, s - 1], radius=int(s * 0.22), fill=BG)
        content = 0.86

    font = ImageFont.truetype(FONT, int(s * 0.34 * content))
    parts = [("Ж", FG), ("→", ACCENT), ("Z", FG)]
    widths = [d.textlength(t, font=font) for t, _ in parts]
    gap = s * 0.02 * content
    x = (s - sum(widths) - gap * 2) / 2
    for (text, color), w in zip(parts, widths):
        d.text((x, s / 2), text, font=font, fill=color, anchor="lm")
        x += w + gap

    return img.resize((size, size), Image.LANCZOS)


def main():
    out = {
        "icons/Icon-192.png": (192, False),
        "icons/Icon-512.png": (512, False),
        "icons/Icon-maskable-192.png": (192, True),
        "icons/Icon-maskable-512.png": (512, True),
        "favicon.png": (32, False),
    }
    for name, (size, maskable) in out.items():
        draw_icon(size, maskable).save(os.path.join(WEB, name))
        print("wrote", name)


if __name__ == "__main__":
    main()
