# breeze-10-applets

Windows 10 style panel applets for Plasma 6.

![Desktop with the widgets](screenshot.png)

![Widgets in action](demo.gif)

## Applets

- **Search** — opens KRunner.
- **Task View** — opens KWin's overview; the mouse wheel switches virtual desktops.
- **Digital Clock** — clock with date and Plasma's calendar popup.
- **Language Selector** — taskbar language indicator synced with Fcitx 5. Scroll to cycle input methods and click to pick one.

## Install

```bash
./install.sh
```

Then add the widgets from **Add Widgets** or **Edit Panel → Add Widgets**.

Requirements: Plasma 6, `kpackagetool6`, `gdbus` and `fcitx5-remote`.

## Credits

Based on **KDE-Windows-Modern** by **Jeysef**
(<https://github.com/Jeysef/KDE-Windows-Modern>). The clock popup is a port of
`CalendarView.qml` from `plasma-workspace`.

License: **GPL-2.0-or-later**. See [LICENSE](LICENSE).
