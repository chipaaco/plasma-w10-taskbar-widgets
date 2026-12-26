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
    ICON_NAMES,
    REFERENCE_EMPTY_512,
    REFERENCE_EMPTY_64,
    REFERENCE_FULL_512,
    REFERENCE_FULL_64,
    SCALED_SYMBOLIC,
    SYMBOLIC_SIZES,
    SYMBOLIC_SOURCE,
    TARGETS,
    THEME,
    index_theme_text,
)

DATA_URI = re.compile(r'base64,([A-Za-z0-9+/=]+)"')
BREEZE_EMPTY_BOXES = {64: (8, 6, 56, 58), 512: (64, 48, 448, 464)}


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

    for icon_name in ICON_NAMES:
        print(f"Native {icon_name} icons:")
        for size, (x, y, width, height) in TARGETS.items():
            path = THEME / "places" / str(size) / f"{icon_name}.svg"
            check(path.exists(), f"Missing {path}")
            if not path.exists():
                continue
            image = wrapper_image(path)
            expected_box = (x, y, x + width, y + height)
            actual_box = image.getchannel("A").getbbox()
            check(image.size == (size, size), f"{icon_name} {size}px canvas is {image.size}")
            check(actual_box == expected_box, f"{icon_name} {size}px bbox is {actual_box}, expected {expected_box}")
            print(f"  {size:3d} px: canvas={image.size[0]}x{image.size[1]} bbox={actual_box} content={width}x{height}")

    print("Symbolic icons:")
    for size in SYMBOLIC_SIZES:
        for icon_name in ICON_NAMES:
            for name in (f"{icon_name}.svg", f"{icon_name}-symbolic.svg"):
                source = SYMBOLIC_SOURCE / str(size) / name
                target = THEME / "places" / str(size) / name
                check(target.exists(), f"Missing {target}")
                if target.exists():
                    check(target.read_bytes() == source.read_bytes(), f"{target} differs from bundled Breeze copy")
        print(f"  {size:3d} px: base + -symbolic copies present for {', '.join(ICON_NAMES)}")
    for size, scale in SCALED_SYMBOLIC:
        link = THEME / "places" / f"{size}@{scale}x"
        target = THEME / "places" / str(size)
        check(link.is_symlink(), f"Missing symlink {link}")
        if link.is_symlink():
            check(link.resolve() == target.resolve(), f"{link} does not point to {target}")
    print("  scaled symlinks: " + ", ".join(f"{size}@{scale}x" for size, scale in SCALED_SYMBOLIC))

    print("Reference comparison assets:")
    reference_checks = (
        ("Breeze empty 64", REFERENCE_EMPTY_64, 64, BREEZE_EMPTY_BOXES[64]),
        ("Breeze empty 512", REFERENCE_EMPTY_512, 512, BREEZE_EMPTY_BOXES[512]),
        ("Breeze full 64", REFERENCE_FULL_64, 64, (9, 5, 61, 58)),
        ("Breeze full 512", REFERENCE_FULL_512, 512, (72, 40, 486, 464)),
    )
    for label, path, size, expected_box in reference_checks:
        check(path.exists(), f"Missing reference {path}")
        if not path.exists():
            continue
        image = Image.open(path).convert("RGBA")
        actual_box = image.getchannel("A").getbbox()
        check(image.size == (size, size), f"{label} reference canvas is {image.size}")
        check(actual_box == expected_box, f"{label} reference bbox is {actual_box}, expected {expected_box}")
        print(f"  {label}: bbox={actual_box} OK")

    for name in (
        "before-after-empty-512.png",
        "before-after-empty-64.png",
        "before-after-full-512.png",
        "before-after-full-64.png",
    ):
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
