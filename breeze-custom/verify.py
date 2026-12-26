#!/usr/bin/env python3
"""Verify the generated Breeze Custom theme and documentation assets."""

from __future__ import annotations

import base64
import io
import re
import sys

from PIL import Image

from build import (
    DOCS,
    REFERENCE_512,
    REFERENCE_64,
    SCALED_SYMBOLIC,
    SYMBOLIC_SIZES,
    SYMBOLIC_SOURCE,
    TARGETS,
    THEME,
    index_theme_text,
)

DATA_URI = re.compile(r'base64,([A-Za-z0-9+/=]+)"')


def wrapper_image(path):
    match = DATA_URI.search(path.read_text(encoding="utf-8"))
    if not match:
        raise ValueError(f"No embedded PNG data URI in {path}")
    return Image.open(io.BytesIO(base64.b64decode(match.group(1)))).convert("RGBA")


def main() -> int:
    errors: list[str] = []

    def check(condition: bool, message: str) -> None:
        if not condition:
            errors.append(message)

    index_path = THEME / "index.theme"
    check(index_path.exists(), "theme/index.theme is missing")
    if index_path.exists():
        check(index_path.read_text(encoding="utf-8") == index_theme_text(), "theme/index.theme differs from generated content")
    check(not list(THEME.rglob("user-trash*.png")), "Theme contains a base PNG that would shadow symbolic SVGs")

    print("Native full-trash icons:")
    for size, (x, y, width, height) in TARGETS.items():
        path = THEME / "places" / str(size) / "user-trash-full.svg"
        check(path.exists(), f"Missing {path}")
        if not path.exists():
            continue
        image = wrapper_image(path)
        expected_box = (x, y, x + width, y + height)
        actual_box = image.getchannel("A").getbbox()
        check(image.size == (size, size), f"{size}px canvas is {image.size}")
        check(actual_box == expected_box, f"{size}px bbox is {actual_box}, expected {expected_box}")
        print(f"  {size:3d} px: canvas={image.size[0]}x{image.size[1]} bbox={actual_box} content={width}x{height}")

    print("Symbolic icons:")
    for size in SYMBOLIC_SIZES:
        for name in ("user-trash-full.svg", "user-trash-full-symbolic.svg"):
            source = SYMBOLIC_SOURCE / str(size) / name
            target = THEME / "places" / str(size) / name
            check(target.exists(), f"Missing {target}")
            if target.exists():
                check(target.read_bytes() == source.read_bytes(), f"{target} differs from bundled Breeze copy")
        print(f"  {size:3d} px: base + -symbolic copies present")
    for size, scale in SCALED_SYMBOLIC:
        link = THEME / "places" / f"{size}@{scale}x"
        target = THEME / "places" / str(size)
        check(link.is_symlink(), f"Missing symlink {link}")
        if link.is_symlink():
            check(link.resolve() == target.resolve(), f"{link} does not point to {target}")
    print("  scaled symlinks: " + ", ".join(f"{size}@{scale}x" for size, scale in SCALED_SYMBOLIC))

    print("Reference comparison assets:")
    for label, path, size in (
        ("Breeze 64", REFERENCE_64, 64),
        ("Breeze 512", REFERENCE_512, 512),
    ):
        check(path.exists(), f"Missing reference {path}")
        if not path.exists():
            continue
        image = Image.open(path).convert("RGBA")
        x, y, width, height = TARGETS[size]
        expected_box = (x, y, x + width, y + height)
        actual_box = image.getchannel("A").getbbox()
        check(image.size == (size, size), f"{label} reference canvas is {image.size}")
        check(actual_box == expected_box, f"{label} reference bbox is {actual_box}, expected {expected_box}")
        print(f"  {label}: bbox={actual_box} matches reference box")

    for name in ("before-after-full-512.png", "before-after-full-64.png"):
        check((DOCS / name).exists(), f"Missing docs/{name}")

    if errors:
        print("\nFAILED:")
        for error in errors:
            print(f"  - {error}")
        return 1
    print("\nAll checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
