# plasma-w10-taskbar-widgets

Breeze-style KDE Plasma panel widgets (Plasmoids) inspired by the Windows 10 taskbar.

![Desktop with the widgets](screenshot.webp)

![Widgets in action](demo.webp)

## Applets

- **Search** — opens KRunner.
- **Task View** — opens KWin's overview; the mouse wheel switches virtual desktops.
- **Digital Clock** — clock with date and Plasma's calendar popup.
- **Language Selector** — taskbar language indicator synced with Fcitx 5. Scroll to cycle input methods and click to pick one.

## Custom icon theme

The [`breeze-custom/`](breeze-custom/) folder contains a reproducible Breeze-derived
icon theme that replaces both trash icons with matching custom artwork: the full
bin with its lid open (`user-trash-full`) and the empty bin with the same lid
closed on top (`user-trash`), using the same visible dimensions. See
[`breeze-custom/README.md`](breeze-custom/README.md) for before/after images,
the build and verification scripts, and installation instructions.

![Before and after the empty trash icon](breeze-custom/docs/before-after-empty-512.png)

![Before and after the full trash icon](breeze-custom/docs/before-after-full-512.png)

## Install

Download the zip for each applet from the
[latest release](https://github.com/chipaaco/plasma-w10-taskbar-widgets/releases/latest)
and install it:

```bash
kpackagetool6 -t Plasma/Applet -i breeze-10-applets-search-1.0.0.zip
```

Then add the widgets from **Add Widgets** or **Edit Panel → Add Widgets**.

The release zips are kept in `packages/`; run `./package.sh` to rebuild them.
Pushing a `v*` tag publishes those zips as a GitHub Release.
`./install.sh` builds and installs them in one step.

Requirements: Plasma 6, `kpackagetool6`, `gdbus` and `fcitx5-remote`.

## Credits

**Digital Clock** is based on **KDE-Windows-Modern** by **Jeysef**
(<https://github.com/Jeysef/KDE-Windows-Modern>), and its popup is a port of
`CalendarView.qml` from `plasma-workspace`.

## License

Search, Task View and Language Selector are **MIT** licensed. See
[LICENSE](LICENSE).

Digital Clock is **GPL-3.0-or-later**. See
[org.kde.windowsmodern.digitalclock/LICENSE](org.kde.windowsmodern.digitalclock/LICENSE).
