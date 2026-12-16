"""Generate the app icons (web, Android and Windows). Needs Pillow and DejaVu fonts."""

import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WEB = os.path.join(ROOT, "flutter_app", "web")
RES = os.path.join(ROOT, "flutter_app", "android", "app", "src", "main", "res")

# Android density buckets: legacy icon is 48dp, adaptive layers are 108dp.
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

BG = (30, 90, 168)
FG = (255, 255, 255)
ACCENT = (255, 214, 102)


def draw_icon(size, maskable, background=True, content=None):
    scale = 4  # draw large, then downsample for smooth edges
    s = size * scale
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    if not background:
        content = content or 0.55
    elif maskable:
        d.rectangle([0, 0, s, s], fill=BG)
        content = content or 0.62  # keep inside the maskable safe zone
    else:
        d.rounded_rectangle([0, 0, s - 1, s - 1], radius=int(s * 0.22), fill=BG)
        content = content or 0.86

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

    write_android_icons()
    write_windows_icon()


def write_windows_icon():
    path = os.path.join(ROOT, "flutter_app", "windows", "runner", "resources", "app_icon.ico")
    sizes = [16, 24, 32, 48, 64, 128, 256]
    images = [draw_icon(size, False) for size in sizes]
    images[-1].save(path, sizes=[(s, s) for s in sizes], append_images=images[:-1])
    print("wrote windows icon")


def write_android_icons():
    for bucket, factor in DENSITIES.items():
        folder = os.path.join(RES, f"mipmap-{bucket}")
        os.makedirs(folder, exist_ok=True)
        # Legacy icon (Android 7 and older).
        draw_icon(round(48 * factor), False).save(os.path.join(folder, "ic_launcher.png"))
        # Adaptive icon foreground: content within the 66dp safe zone.
        draw_icon(round(108 * factor), True, background=False).save(
            os.path.join(folder, "ic_launcher_foreground.png"))
    print("wrote android mipmaps")

    anydpi = os.path.join(RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    with open(os.path.join(anydpi, "ic_launcher.xml"), "w") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@color/ic_launcher_background"/>\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
            '    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>\n'
            '</adaptive-icon>\n'
        )
    with open(os.path.join(RES, "values", "colors.xml"), "w") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<resources>\n'
            '    <color name="ic_launcher_background">#%02X%02X%02X</color>\n'
            '</resources>\n' % BG
        )
    print("wrote adaptive icon")


if __name__ == "__main__":
    main()
