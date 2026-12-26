# Breeze Custom icon theme

A small KDE Plasma icon theme that inherits [Breeze](https://develop.kde.org/frameworks/breeze-icons/)
and replaces only the full trash icon (`user-trash-full`) with custom artwork.
The empty trash icon (`user-trash`) stays Breeze's original icon at every size,
and Dolphin's Places sidebar keeps using Breeze-style symbolic icons.

## Before and after

Only `user-trash-full` changes. "Before" is Breeze's original icon; "After" is
the custom icon adjusted to the same visible bounding box.

![Before and after the full trash icon at 512x512](docs/before-after-full-512.png)

At 64 px the custom icon is a native 64 px raster, not a 512 px image downscaled
at render time. This avoids aliasing on the thin slanted lid and handle:

![Before and after the full trash icon at 64 px, 5x zoom](docs/before-after-full-64.png)

`user-trash` (empty) is not overridden: it resolves to Breeze's original
symbolic files at 16/22 px and Breeze's original color icon at desktop sizes.

## Visible geometry

Each native icon has the same non-transparent bounding box as Breeze's
`user-trash-full` icon at that size:

| Size | Bounding box `(x0, y0, x1, y1)` | Content | Margins `(L, T, R, B)` |
|---:|---|---:|---:|
| 32 px | `(6, 4, 32, 30)` | 26 × 26 | 6, 4, 0, 2 |
| 48 px | `(5, 7, 46, 44)` | 41 × 37 | 5, 7, 2, 4 |
| 64 px | `(9, 5, 61, 58)` | 52 × 53 | 9, 5, 3, 6 |
| 96 px | `(18, 12, 93, 88)` | 75 × 76 | 18, 12, 3, 8 |
| 128 px | `(24, 16, 124, 117)` | 100 × 101 | 24, 16, 4, 11 |
| 256 px | `(48, 32, 248, 234)` | 200 × 202 | 48, 32, 8, 22 |
| 512 px | `(72, 40, 486, 464)` | 414 × 424 | 72, 40, 26, 48 |

The 512 px reference is Breeze's `places/64/user-trash-full.svg` rendered at
512×512, the frame used to normalize the artwork and generate the comparison
image. KDE's icon loader uses Breeze's 96 px scalable SVG for 512 px requests;
that file has a slightly different drawing (bounding box 400 × 403).

## How the icon was produced

1. The custom `assets/source/user-trash-full.png` source is 1024 × 1024. It
   contains near-invisible alpha noise (alpha ≤ 2) across the canvas.
2. All pixels with alpha ≤ 4 are cleared, then the image is trimmed to its real
   bounding box `(151, 184, 869, 875)`, which is 718 × 691 px.
3. A native icon is generated for every target size directly from that trimmed
   source with Lanczos resampling. Faint resampling fringe and isolated specks
   are removed after resizing.
4. At 512 px the target is 414 × 424 px. Matching both dimensions requires a
   horizontal scale of `414/718 = 0.5766` and a vertical scale of
   `424/691 = 0.6136`, i.e. a relative vertical stretch of 6.4 %. This makes the
   custom icon occupy exactly the same visible area as the Breeze reference.
5. Each native PNG is embedded as a base64 data URI inside a size-specific SVG
   wrapper (`width`/`height`/`viewBox` equal to the native size). When KDE asks
   for exactly that size, the wrapper is rendered 1:1 with no resampling.

`assets/source/user-trash.png` is the original custom empty-trash artwork, kept
only for provenance. It is intentionally not built or installed; the empty
trash icon is Breeze's original.

## Why the theme is structured this way

These details matter if you edit the theme or rebuild it with an agent:

- **Symbolic icons at 16/22/24 px are shipped by this theme.** KDE's
  `KIconLoader` resolves `user-trash-full-symbolic` by stripping `-symbolic` and
  checking the base name inside the same theme before it looks at inherited
  themes. Without local symbolic copies, Dolphin's Places sidebar would show the
  custom color icon instead of the monochrome Breeze icon.
- **The symbolic SVG copies use `FollowsColorScheme=true`.** This lets
  `KIconLoader` recolor them from the active palette in light and dark schemes.
  `ScaledDirectories` with `16@2x`–`24@3x` directory symlinks covers HiDPI.
- **There are no base `user-trash-full.png` files in the theme.** KDE tries
  `.png` before `.svg` across every directory of a theme, regardless of the
  requested size. A base PNG would therefore shadow the symbolic SVGs at
  16/22/24 px. All raster variants are wrapped in `.svg` files instead.
- **Every common size has its own native raster.** Wrapping only the 512 px PNG
  makes Qt's SVG renderer downscale it by 8× at 64 px, which produces visible
  stair-stepping on the slanted lid and handle edges. Native per-size rasters
  keep the edges clean. At 2x/3x scale, KDE automatically picks the next native
  size (for example, 64 logical px at 2x uses the native 128 px icon).
- **`user-trash` is not present in the theme at all.** Its lookup falls through
  to the inherited `breeze` theme, so the empty icon stays original Breeze.

## Repository layout

```text
breeze-custom/
├── README.md
├── build.py                  # Regenerates theme/ and docs/ from assets/
├── verify.py                 # Checks structure, wrappers, bboxes and references
├── install.sh                # Installs the theme, clears cache and applies it
├── assets/
│   ├── source/               # Original custom PNGs (1024x1024)
│   ├── reference/            # Breeze original renders for before/after images
│   └── breeze-symbolic/      # Breeze symbolic SVGs + COPYING-ICONS
├── docs/                     # Generated before/after images used in this README
└── theme/                    # Generated, ready-to-install XDG icon theme
    ├── index.theme
    └── places/
        ├── 16/ 22/ 24/       # Symbolic SVG copies from Breeze
        ├── 16@2x -> 16 ...   # Symlinks for scaled symbolic icons
        └── 32/ 48/ 64/ 96/ 128/ 256/ 512/  # user-trash-full.svg wrappers
```

## Rebuild and verify

Requirements: Python 3 with Pillow (`python3-pil` on Fedora) and Bash. Fonts are
only needed to regenerate the documentation images; `build.py` uses Noto Sans
or DejaVu Sans when available.

```bash
python3 build.py
python3 verify.py
```

`build.py` recreates `theme/` and `docs/` deterministically from `assets/`.
`verify.py` checks `index.theme`, every embedded PNG's canvas and bounding box,
the symbolic copies and symlinks, and the Breeze reference boxes.

## Install and apply

```bash
./install.sh
```

This copies `theme/` to `${XDG_DATA_HOME:-~/.local/share}/icons/breeze-custom`,
removes the old directory first, deletes KDE's icon cache, applies the theme
with `plasma-changeicons` and rebuilds the service cache. Use
`./install.sh --no-apply` to install without changing the active theme.

Manual equivalent:

```bash
rm -rf ~/.local/share/icons/breeze-custom
cp -a theme ~/.local/share/icons/breeze-custom
rm -f ~/.cache/icon-cache.kcache
/usr/libexec/plasma-changeicons breeze
/usr/libexec/plasma-changeicons breeze-custom
kbuildsycoca6 --noincremental
```

If the desktop or Dolphin does not refresh immediately, restart the shell or
log out and back in:

```bash
systemctl --user restart plasma-plasmashell.service
```

### GUI

1. Open **System Settings → Colors & Themes → Icons**
   (`systemsettings kcm_icons`).
2. Select **Breeze Custom**.
3. Click **Apply**. If it is not listed, clear the icon cache as above and
   reopen System Settings.

### KDE command notes

- `plasma-apply-icontheme` does **not** exist on Fedora 45 / Plasma 6.8.4 (it is
  not part of `plasma-workspace`). The real helper is
  `/usr/libexec/plasma-changeicons <theme-name>` on Fedora; other distributions
  may place it under `/usr/lib/plasma-changeicons` or
  `/usr/lib/x86_64-linux-gnu/libexec/plasma-changeicons`.
- Never run `plasma-changeicons --help`. It takes exactly one argument and
  treats any argument, including `--help`, as a theme name and writes it to
  `kdeglobals`.
- Toggling `breeze` → `breeze-custom` after deleting `icon-cache.kcache` forces
  running applications to reload the icon theme even when `breeze-custom` was
  already active.

## Troubleshooting

- **Dolphin's Places sidebar shows the color custom icon instead of a symbolic
  icon:** make sure `places/16`, `places/22` and `places/24` still contain both
  `user-trash-full.svg` and `user-trash-full-symbolic.svg`, that the `@2x`/`@3x`
  symlinks exist, and that no `user-trash*.png` was added to the theme. Then
  reinstall, clear the cache and restart Dolphin.
- **The icon looks pixelated or streaked at 64 px:** verify that `places/64`
  contains a wrapper whose embedded PNG is 64 × 64, not the 512 px master. Run
  `python3 verify.py`.
- **The icon looks smaller than Breeze's original full icon:** check the
  bounding boxes in the table above with `python3 verify.py`. In particular,
  64 px must be 52 × 53 at `(9, 5, 61, 58)` and 512 px must be 414 × 424 at
  `(72, 40, 486, 464)`.

## Credits and licensing

- The custom trash artwork in `assets/source/` is part of this repository.
- The symbolic SVGs under `assets/breeze-symbolic/` and
  `theme/places/{16,22,24}/` are unmodified copies from KDE's Breeze Icon Theme,
  licensed under LGPL-3.0-or-later. See
  [`assets/breeze-symbolic/COPYING-ICONS`](assets/breeze-symbolic/COPYING-ICONS).
- The original Breeze reference PNGs in `assets/reference/` are renders of
  Breeze's `user-trash-full.svg` and follow the same Breeze license.
