#!/usr/bin/env python3
"""Build the Breeze Custom icon theme and its before/after documentation images."""

from __future__ import annotations

import base64
import io
import shutil
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent
ASSETS = ROOT / "assets"
THEME = ROOT / "theme"
DOCS = ROOT / "docs"
SOURCE_FULL = ASSETS / "source" / "user-trash-full.png"
SYMBOLIC_SOURCE = ASSETS / "breeze-symbolic" / "places"
REFERENCE_EMPTY_512 = ASSETS / "reference" / "breeze-user-trash-512.png"
REFERENCE_EMPTY_64 = ASSETS / "reference" / "breeze-user-trash-64.png"
REFERENCE_FULL_512 = ASSETS / "reference" / "breeze-user-trash-full-512.png"
REFERENCE_FULL_64 = ASSETS / "reference" / "breeze-user-trash-full-64.png"

ALPHA_FLOOR = 4
EXPECTED_SOURCE_BOX = (151, 184, 869, 875)
TARGETS = {
    32: (6, 4, 26, 26),
    48: (5, 7, 41, 37),
    64: (9, 5, 52, 53),
    96: (18, 12, 75, 76),
    128: (24, 16, 100, 101),
    256: (48, 32, 200, 202),
    512: (72, 40, 414, 424),
}
SYMBOLIC_SIZES = (16, 22, 24)
SCALED_SYMBOLIC = tuple((size, scale) for size in SYMBOLIC_SIZES for scale in (2, 3))
ICON_NAMES = ("user-trash", "user-trash-full")

BG = "#252930"
CELL_BG = "#30353e"
CELL_BORDER = "#3f4652"
TEXT = "#f3f4f6"
MUTED = "#aab3c0"


def clean_noise(image: Image.Image) -> Image.Image:
    result = image.copy()
    pixels = result.load()
    for y in range(result.height):
        for x in range(result.width):
            if pixels[x, y][3] <= ALPHA_FLOOR:
                pixels[x, y] = (0, 0, 0, 0)
    return result


def remove_small_components(image: Image.Image, min_area: int = 8) -> Image.Image:
    result = image.copy()
    pixels = result.load()
    width, height = result.size
    seen = bytearray(width * height)
    for y in range(height):
        for x in range(width):
            start = y * width + x
            if seen[start] or pixels[x, y][3] == 0:
                continue
            stack = [(x, y)]
            seen[start] = 1
            component = []
            while stack:
                cx, cy = stack.pop()
                component.append((cx, cy))
                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    if 0 <= nx < width and 0 <= ny < height:
                        index = ny * width + nx
                        if not seen[index] and pixels[nx, ny][3] > 0:
                            seen[index] = 1
                            stack.append((nx, ny))
            if len(component) < min_area:
                for cx, cy in component:
                    pixels[cx, cy] = (0, 0, 0, 0)
    return result


def extract_layers(image: Image.Image) -> tuple[Image.Image, Image.Image]:
    """Split the custom full source into its two components: bin body and lid."""
    width, height = image.size
    pixels = image.load()
    seen = bytearray(width * height)
    components = []
    for y in range(height):
        for x in range(width):
            start = y * width + x
            if seen[start] or pixels[x, y][3] == 0:
                continue
            stack = [(x, y)]
            seen[start] = 1
            points = []
            while stack:
                cx, cy = stack.pop()
                points.append((cx, cy))
                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    if 0 <= nx < width and 0 <= ny < height:
                        index = ny * width + nx
                        if not seen[index] and pixels[nx, ny][3] > 0:
                            seen[index] = 1
                            stack.append((nx, ny))
            components.append(points)
    components.sort(key=len, reverse=True)
    if len(components) < 2 or len(components[1]) < 1000:
        raise RuntimeError(f"Expected body and lid components in the source, found {len(components)}")
    if any(len(points) >= 100 for points in components[2:]):
        raise RuntimeError("Unexpected third large component in the source")

    # Tiny remaining components are alpha resampling specks and are intentionally ignored.
    layers = []
    for points in components[:2]:
        xs = [point[0] for point in points]
        ys = [point[1] for point in points]
        box = (min(xs), min(ys), max(xs) + 1, max(ys) + 1)
        layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
        layer_pixels = layer.load()
        for x, y in points:
            layer_pixels[x, y] = pixels[x, y]
        layers.append(layer.crop(box))
    return layers[0], layers[1]


def build_empty_master(source: Image.Image) -> Image.Image:
    """Close the custom lid over the custom bin; the result fills the full icon's 718x691 crop."""
    body, lid = extract_layers(source)
    # The open lid leans about 4 degrees from vertical; 86 degrees levels it.
    lid = lid.rotate(86, expand=True, resample=Image.Resampling.BICUBIC)
    lid = clean_noise(lid)
    lid = lid.crop(lid.getchannel("A").getbbox())

    source_box = source.getchannel("A").getbbox()
    width, height = source_box[2] - source_box[0], source_box[3] - source_box[1]
    lid = clean_noise(lid.resize((width, lid.height), Image.Resampling.LANCZOS))
    master = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    master.alpha_composite(body, ((width - body.width) // 2, height - body.height))
    master.alpha_composite(lid, (0, 0))
    expected_box = (0, 0, width, height)
    actual_box = master.getchannel("A").getbbox()
    if actual_box != expected_box:
        raise RuntimeError(f"Empty master bbox {actual_box} does not match expected {expected_box}")
    return master


def index_theme_text() -> str:
    sizes = [16, 22, 24, 32, 48, 64, 96, 128, 256, 512]
    dirs = ",".join(f"places/{size}" for size in sizes)
    scaled_dirs = ",".join(f"places/{size}@{scale}x" for size, scale in SCALED_SYMBOLIC)
    parts = [
        "[Icon Theme]",
        "Name=Breeze Custom",
        "Comment=Breeze con papelera personalizada",
        "Inherits=breeze",
        "FollowsColorScheme=true",
        f"Directories={dirs}",
        f"ScaledDirectories={scaled_dirs}",
    ]
    for size in sizes:
        parts += ["", f"[places/{size}]", f"Size={size}", "Context=Places", "Type=Fixed"]
    for size, scale in SCALED_SYMBOLIC:
        parts += [
            "",
            f"[places/{size}@{scale}x]",
            f"Size={size}",
            f"Scale={scale}",
            "Context=Places",
            "Type=Fixed",
        ]
    return "\n".join(parts) + "\n"


def wrapper_svg(png_bytes: bytes, size: int) -> str:
    data = base64.b64encode(png_bytes).decode("ascii")
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
        f'width="{size}" height="{size}" viewBox="0 0 {size} {size}">\n'
        f'  <image x="0" y="0" width="{size}" height="{size}" xlink:href="data:image/png;base64,{data}"/>\n'
        f"</svg>\n"
    )


def png_bytes(image: Image.Image) -> bytes:
    buffer = io.BytesIO()
    image.save(buffer, format="PNG", optimize=True)
    return buffer.getvalue()


def build_native_icon(master: Image.Image, size: int) -> Image.Image:
    x, y, width, height = TARGETS[size]
    resized = remove_small_components(clean_noise(master.resize((width, height), Image.Resampling.LANCZOS)))
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(resized, (x, y))
    expected_box = (x, y, x + width, y + height)
    actual_box = canvas.getchannel("A").getbbox()
    if actual_box != expected_box:
        raise RuntimeError(f"{size}px icon bbox {actual_box} does not match expected {expected_box}")
    return canvas


def load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    style = "Bold" if bold else "Regular"
    candidates = []
    if shutil.which("fc-match"):
        try:
            match = subprocess.check_output(
                ["fc-match", "-f", "%{file}", f"Noto Sans:style={style}"],
                text=True,
                stderr=subprocess.DEVNULL,
            ).strip()
            if match:
                candidates.append(match)
        except (subprocess.CalledProcessError, OSError):
            pass
    candidates += [
        f"/usr/share/fonts/google-noto/NotoSans-{style}.ttf",
        f"/usr/share/fonts/truetype/dejavu/DejaVuSans{'-Bold' if bold else ''}.ttf",
    ]
    for candidate in candidates:
        try:
            return ImageFont.truetype(candidate, size)
        except OSError:
            continue
    return ImageFont.load_default(size=size)


def compose_comparison(
    before: Image.Image,
    after: Image.Image,
    out_path: Path,
    title: str,
    subtitle: str,
    zoom: int,
    label_before: str,
    label_after: str,
) -> None:
    margin = 32
    gap = 32 if zoom == 1 else 40
    header = 96
    label_height = 64
    footer = 24
    icon_side = before.width * zoom
    width = margin * 2 + icon_side * 2 + gap
    height = header + icon_side + label_height + footer

    canvas = Image.new("RGBA", (width, height), BG)
    draw = ImageDraw.Draw(canvas)
    title_font = load_font(25, bold=True)
    subtitle_font = load_font(15)
    label_font = load_font(20, bold=True)

    draw.text((margin, 18), title, font=title_font, fill=TEXT)
    draw.text((margin, 54), subtitle, font=subtitle_font, fill=MUTED)

    resample = Image.Resampling.NEAREST if zoom > 1 else Image.Resampling.LANCZOS
    for index, (icon, label) in enumerate(((before, label_before), (after, label_after))):
        x0 = margin + index * (icon_side + gap)
        y0 = header
        draw.rounded_rectangle(
            (x0 - 1, y0 - 1, x0 + icon_side + 1, y0 + icon_side + 1),
            radius=16,
            fill=CELL_BG,
            outline=CELL_BORDER,
            width=1,
        )
        rendered = icon.resize((icon_side, icon_side), resample) if zoom > 1 else icon
        canvas.alpha_composite(rendered, (x0, y0))
        draw.text(
            (x0 + icon_side / 2, y0 + icon_side + label_height / 2),
            label,
            font=label_font,
            fill=TEXT,
            anchor="mm",
        )

    out_path.parent.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(out_path, format="PNG", optimize=True)


def build_theme() -> dict[str, dict[int, Image.Image]]:
    original = clean_noise(Image.open(SOURCE_FULL).convert("RGBA"))
    source_box = original.getchannel("A").getbbox()
    if source_box != EXPECTED_SOURCE_BOX:
        raise RuntimeError(f"Unexpected source trim box {source_box}; expected {EXPECTED_SOURCE_BOX}")
    full_master = original.crop(source_box)
    empty_master = build_empty_master(original)
    masters = {"user-trash": empty_master, "user-trash-full": full_master}

    shutil.rmtree(THEME, ignore_errors=True)
    places = THEME / "places"

    for size in SYMBOLIC_SIZES:
        directory = places / str(size)
        directory.mkdir(parents=True, exist_ok=True)
        for icon_name in ICON_NAMES:
            for name in (f"{icon_name}.svg", f"{icon_name}-symbolic.svg"):
                shutil.copyfile(SYMBOLIC_SOURCE / str(size) / name, directory / name)
        for scale in (2, 3):
            link = places / f"{size}@{scale}x"
            link.symlink_to(str(size), target_is_directory=True)

    native_icons: dict[str, dict[int, Image.Image]] = {name: {} for name in ICON_NAMES}
    for size in TARGETS:
        directory = places / str(size)
        directory.mkdir(parents=True, exist_ok=True)
        for icon_name in ICON_NAMES:
            icon = build_native_icon(masters[icon_name], size)
            native_icons[icon_name][size] = icon
            (directory / f"{icon_name}.svg").write_text(wrapper_svg(png_bytes(icon), size), encoding="utf-8")

    (THEME / "index.theme").write_text(index_theme_text(), encoding="utf-8")

    before_empty_512 = Image.open(REFERENCE_EMPTY_512).convert("RGBA")
    before_empty_64 = Image.open(REFERENCE_EMPTY_64).convert("RGBA")
    before_full_512 = Image.open(REFERENCE_FULL_512).convert("RGBA")
    before_full_64 = Image.open(REFERENCE_FULL_64).convert("RGBA")
    compose_comparison(
        before_empty_512,
        native_icons["user-trash"][512],
        DOCS / "before-after-empty-512.png",
        "user-trash (empty): before and after",
        "512 x 512 canvas; the closed-lid custom icon matches the custom full icon's box.",
        1,
        "Before - Breeze original",
        "After - Breeze Custom",
    )
    compose_comparison(
        before_empty_64,
        native_icons["user-trash"][64],
        DOCS / "before-after-empty-64.png",
        "user-trash (empty) at 64 px",
        "Native 64 px icon, 5x nearest-neighbour zoom; same 52 x 53 box as the custom full.",
        5,
        "Before - Breeze original",
        "After - Breeze Custom",
    )
    compose_comparison(
        before_full_512,
        native_icons["user-trash-full"][512],
        DOCS / "before-after-full-512.png",
        "user-trash-full: before and after",
        "512 x 512 canvas; transparent icons composited on a dark background.",
        1,
        "Before - Breeze original",
        "After - Breeze Custom",
    )
    compose_comparison(
        before_full_64,
        native_icons["user-trash-full"][64],
        DOCS / "before-after-full-64.png",
        "user-trash-full at 64 px",
        "Native 64 px icon, 5x nearest-neighbour zoom to show edge quality.",
        5,
        "Before - Breeze original",
        "After - Breeze Custom",
    )
    return native_icons


def main() -> None:
    build_theme()
    print("Built theme/ and docs/ for both trash states:")
    for size in sorted(TARGETS):
        x, y, width, height = TARGETS[size]
        print(f"  {size:3d} px  bbox=({x}, {y}, {x + width}, {y + height})  content={width}x{height}")
    print("  symbolic sizes:", ", ".join(str(size) for size in SYMBOLIC_SIZES))
    print("  icon names:", ", ".join(ICON_NAMES))


if __name__ == "__main__":
    main()
