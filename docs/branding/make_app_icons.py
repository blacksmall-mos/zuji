#!/usr/bin/env python3
"""把 docs/branding/logo-source.png 处理成各平台 App 图标。

用法（在仓库根目录）：
    python docs/branding/make_app_icons.py

输出：
  - docs/branding/app-icon-cream-1024.png      主图标（纸感米白底 + 藏青邮戳）
  - docs/branding/app-icon-vibrant-1024.png    青春撞色备选（橙黄渐变 + 奶油白邮戳）
  - docs/branding/app-icon-preview.png         两版对比预览图
  - docs/branding/logo-transparent-1024.png    透明底藏青标志（可放进 App 内使用）
  - Android mipmap / 自适应图标、iOS AppIcon、Web 图标与 favicon、Windows ico
"""
from __future__ import annotations

import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
BRAND_DIR = ROOT / "docs" / "branding"
SRC = BRAND_DIR / "logo-source.png"
APP_DIR = ROOT / "app"

CREAM = (246, 244, 239)          # #F6F4EF 暖纸白
NAVY = (27, 49, 68)              # #1B3144 藏青
SUNRISE_A = (255, 122, 69)       # #FF7A45 落日橙
SUNRISE_B = (255, 200, 61)       # #FFC83D 向日葵黄
BRIGHT_CREAM = (255, 247, 232)   # #FFF7E8 奶油白

MASTER = 2048
ROUND_RADIUS = 0.225


def extract_mark_mask() -> Image.Image:
    """从原图提取邮戳的透明蒙版（去纸底，保留手盖缺墨质感）。"""
    img = Image.open(SRC).convert("RGB")
    arr = np.asarray(img).astype(np.float32)
    lum = arr @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    bg = float(np.percentile(lum, 92))
    ink = float(np.percentile(lum, 1.5))
    raw = np.clip((bg - lum) / max(bg - ink, 1e-3), 0.0, 1.0)
    alpha = np.clip((raw - 0.12) / 0.78, 0.0, 1.0)

    ys, xs = np.where(alpha > 0.45)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    print(f"source {img.size} bg_lum={bg:.1f} ink_lum={ink:.1f} bbox=({x0},{y0})-({x1},{y1})")

    side = max(x1 - x0, y1 - y0)
    pad = int(side * 0.03)
    side2 = side + pad * 2
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    ax0, ay0 = cx - side2 // 2, cy - side2 // 2
    crop = np.zeros((side2, side2), dtype=np.float32)
    sx0, sy0 = max(ax0, 0), max(ay0, 0)
    sx1, sy1 = min(ax0 + side2, alpha.shape[1]), min(ay0 + side2, alpha.shape[0])
    crop[sy0 - ay0:sy1 - ay0, sx0 - ax0:sx1 - ax0] = alpha[sy0:sy1, sx0:sx1]
    return Image.fromarray((crop * 255).astype(np.uint8), "L")


def colored_mark(mask: Image.Image, size: int, rgb: tuple[int, int, int]) -> Image.Image:
    m = mask.resize((size, size), Image.LANCZOS)
    rgba = Image.new("RGBA", (size, size), (rgb[0], rgb[1], rgb[2], 0))
    rgba.putalpha(m)
    return rgba


def gradient_bg(size: int, c1: tuple[int, int, int], c2: tuple[int, int, int]) -> Image.Image:
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    t = (x + y) / (2.0 * (size - 1))
    arr = np.zeros((size, size, 3), dtype=np.float32)
    for i in range(3):
        arr[:, :, i] = c1[i] + (c2[i] - c1[i]) * t
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def make_master(
    mask: Image.Image,
    mark_rgb: tuple[int, int, int] = NAVY,
    bg: tuple[int, int, int] = CREAM,
    gradient: tuple[tuple[int, int, int], tuple[int, int, int]] | None = None,
    ratio: float = 0.78,
) -> Image.Image:
    bg_img = gradient_bg(MASTER, *gradient) if gradient else Image.new("RGB", (MASTER, MASTER), bg)
    mark_px = int(round(MASTER * ratio))
    mk = colored_mark(mask, mark_px, mark_rgb)
    off = (MASTER - mark_px) // 2
    bg_img.paste(mk, (off, off), mk)
    return bg_img.convert("RGBA")


def rounded_mask(size: int, radius_ratio: float = ROUND_RADIUS) -> Image.Image:
    ss = 4
    big = Image.new("L", (size * ss, size * ss), 0)
    ImageDraw.Draw(big).rounded_rectangle(
        [0, 0, size * ss - 1, size * ss - 1],
        radius=int(size * ss * radius_ratio),
        fill=255,
    )
    return big.resize((size, size), Image.LANCZOS)


def rounded_icon(master: Image.Image, size: int) -> Image.Image:
    img = master.resize((size, size), Image.LANCZOS)
    img.putalpha(rounded_mask(size))
    return img


def foreground(mask: Image.Image, size: int, ratio: float, rgb: tuple[int, int, int]) -> Image.Image:
    """自适应图标前景层：透明底，图形收在 66/108 安全区内。"""
    fg = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mark_px = int(round(size * ratio))
    mk = colored_mark(mask, mark_px, rgb)
    off = (size - mark_px) // 2
    fg.alpha_composite(mk, (off, off))
    return fg


def save_png(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, "PNG", optimize=True)


def build_android(mask: Image.Image, cream_master: Image.Image) -> None:
    res = APP_DIR / "android" / "app" / "src" / "main" / "res"
    densities = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}
    for name, s in densities.items():
        d = res / f"mipmap-{name}"
        save_png(rounded_icon(cream_master, int(round(48 * s))), d / "ic_launcher.png")
        save_png(foreground(mask, int(round(108 * s)), 0.60, NAVY), d / "ic_launcher_foreground.png")

    anydpi = res / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        '</adaptive-icon>\n',
        encoding="utf-8",
    )


def build_ios(cream_master: Image.Image) -> None:
    icon_dir = APP_DIR / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    contents = json.loads((icon_dir / "Contents.json").read_text(encoding="utf-8"))
    for entry in contents["images"]:
        px = int(round(float(entry["size"].split("x")[0]) * float(entry["scale"].rstrip("x"))))
        img = cream_master.resize((px, px), Image.LANCZOS).convert("RGB")
        save_png(img, icon_dir / entry["filename"])
    print(f"iOS: wrote {len(contents['images'])} icon sizes")


def build_web(mask: Image.Image, cream_master: Image.Image) -> None:
    web = APP_DIR / "web"
    icons = web / "icons"
    save_png(cream_master.resize((192, 192), Image.LANCZOS).convert("RGB"), icons / "Icon-192.png")
    save_png(cream_master.resize((512, 512), Image.LANCZOS).convert("RGB"), icons / "Icon-512.png")

    # maskable：内容收进安全区，背景铺满（不能在四角留透明）
    for px in (192, 512):
        bg = Image.new("RGBA", (px, px), CREAM + (255,))
        fg = foreground(mask, px, 0.60, NAVY)
        bg.alpha_composite(fg)
        save_png(bg.convert("RGB"), icons / f"Icon-maskable-{px}.png")

    save_png(rounded_icon(cream_master, 32), web / "favicon.png")


def build_windows(cream_master: Image.Image) -> None:
    ico_path = APP_DIR / "windows" / "runner" / "resources" / "app_icon.ico"
    img = rounded_icon(cream_master, 256)
    img.save(
        ico_path,
        format="ICO",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )


def build_preview(cream_master: Image.Image, vibrant_master: Image.Image) -> None:
    W, H = 1280, 710
    canvas = Image.new("RGB", (W, H), (238, 234, 225))
    d = ImageDraw.Draw(canvas)
    font_path = APP_DIR / "fonts" / "LXGWWenKaiLite-Regular.ttf"
    title_font = ImageFont.truetype(str(font_path), 40)
    label_font = ImageFont.truetype(str(font_path), 24)
    small_font = ImageFont.truetype(str(font_path), 18)

    d.text((72, 48), "足迹 · 云游集章册  App 图标", font=title_font, fill=(27, 49, 68))

    def place(master: Image.Image, x: int, y: int, size: int, label: str) -> None:
        icon = rounded_icon(master, size)
        # soft shadow
        shadow = Image.new("RGBA", (size + 60, size + 60), (0, 0, 0, 0))
        sh = Image.new("RGBA", (size, size), (30, 30, 30, 70))
        sh.putalpha(Image.composite(Image.new("L", (size, size), 90), Image.new("L", (size, size), 0), rounded_mask(size)))
        shadow.alpha_composite(sh, (30, 38))
        shadow = shadow.filter(ImageFilter.GaussianBlur(18))
        canvas.paste(shadow, (x - 30, y - 24), shadow)
        canvas.paste(icon, (x, y), icon)
        d.text((x, y + size + 22), label, font=label_font, fill=(27, 49, 68))

    place(cream_master, 90, 150, 320, "经典纸感版（已设为默认）")
    place(vibrant_master, 460, 150, 320, "元气橙黄版（备选）")

    # small-size legibility strip
    d.text((850, 150), "小尺寸效果", font=label_font, fill=(27, 49, 68))
    y = 200
    for px in (128, 96, 64, 48, 32):
        ic = rounded_icon(cream_master, px)
        canvas.paste(ic, (860, y), ic)
        d.text((860 + px + 24, y + px // 2 - 12), f"{px} × {px}", font=small_font, fill=(92, 89, 82))
        y += px + 18

    d.text((850, 668), "图标图形：邮戳 + 纸飞机", font=small_font, fill=(92, 89, 82))
    canvas.save(BRAND_DIR / "app-icon-preview.png", "PNG", optimize=True)


def main() -> None:
    mask = extract_mark_mask()

    cream_master = make_master(mask, mark_rgb=NAVY, bg=CREAM)
    vibrant_master = make_master(
        mask,
        mark_rgb=BRIGHT_CREAM,
        gradient=(SUNRISE_A, SUNRISE_B),
    )

    # standalone brand exports
    save_png(cream_master.resize((1024, 1024), Image.LANCZOS).convert("RGB"),
             BRAND_DIR / "app-icon-cream-1024.png")
    save_png(vibrant_master.resize((1024, 1024), Image.LANCZOS).convert("RGB"),
             BRAND_DIR / "app-icon-vibrant-1024.png")
    save_png(colored_mark(mask, 1024, NAVY), BRAND_DIR / "logo-transparent-1024.png")
    save_png(colored_mark(mask, 1024, BRIGHT_CREAM), BRAND_DIR / "logo-transparent-cream-1024.png")
    build_preview(cream_master, vibrant_master)

    # in-app asset bundle
    assets = APP_DIR / "assets" / "branding"
    save_png(cream_master.resize((1024, 1024), Image.LANCZOS).convert("RGB"),
             assets / "app_icon.png")
    save_png(colored_mark(mask, 512, NAVY), assets / "logo_transparent.png")

    build_android(mask, cream_master)
    build_ios(cream_master)
    build_web(mask, cream_master)
    build_windows(cream_master)
    print("done: icons written to platform folders")


if __name__ == "__main__":
    main()
