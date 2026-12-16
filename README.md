# breeze-10-applets

Cinco applets para el panel de Plasma 6 con aspecto de **Windows 10**:

- **Search** — botón de lupa (`system-search-symbolic` de Breeze) que abre
  KRunner. Pensado para ubicarse entre el lanzador de aplicaciones y el
  gestor de tareas con solo iconos.
- **Task View** — botón con el icono
  `virtual-desktops-symbolic` de Breeze que muestra la
  vista general de KWin (todos los escritorios virtuales y las ventanas
  abiertas). Su tooltip indica el escritorio virtual actual y la rueda del
  mouse sobre el botón cambia de escritorio. Va al lado de **Search**.
- **Search** y **Task View** incluyen una página **Icon** (experimental) en sus
  preferencias para elegir cualquier icono de Breeze sin recompilar el widget.
- **Digital Clock** — reloj con la fecha al mismo tamaño que la hora, formato
  personalizable y el popup de calendario estándar de Plasma.
- **Notifications** — historial de notificaciones con el icono
  `viewlog-symbolic` de Breeze. Al hacer clic abre el mismo panel que el widget
  **Notificaciones** de Plasma (con el interruptor de *No molestar*, agrupación
  por aplicación, acciones y botones de cierre); el clic central activa o
  desactiva *No molestar*. Está pensado para ubicarse entre el reloj y
  Show Desktop.
- **Show Desktop** — franja de 1 px junto al borde del panel que muestra el
  escritorio al hacer clic; distancia entre el borde y la línea configurable
  (3–24 px).

## Créditos

Este proyecto es una reorganización de **KDE-Windows-Modern**, creado por
**Jeysef** (<https://github.com/Jeysef/KDE-Windows-Modern>). Todo el mérito del
diseño original es suyo.

- Show Desktop se basa además en el trabajo de **Chris Holland (Zren)**.
- El popup del reloj es un port de `CalendarView.qml` de `plasma-workspace`
  (KDE), con autores como Sebastian Kügler, Martin Klapetek, Carl Schwan e
  ivan tkachenko.
- El panel de Notifications es un port del applet `notifications` de
  `plasma-workspace` (KDE), obra de Kai Uwe Broulik y Marco Martin, entre
  otros. Usa el mismo modelo de notificaciones del servidor de Plasma.

Licencia: **GPL-2.0-or-later**. Ver [LICENSE](LICENSE).

## Contenido

```
breeze-10-applets/
├── packages/
│   ├── breeze-10-applets-digitalclock-1.2.5.zip
│   ├── breeze-10-applets-notifications-1.0.0.zip
│   ├── breeze-10-applets-overview-1.0.0.zip
│   ├── breeze-10-applets-search-1.0.0.zip
│   └── breeze-10-applets-showdesktop-1.2.5.zip
├── org.kde.windowsmodern.digitalclock/       # código fuente
├── org.kde.windowsmodern.notifications/      # código fuente
├── org.kde.windowsmodern.overview/           # código fuente
├── org.kde.windowsmodern.search/             # código fuente
├── org.kde.windowsmodern.showdesktop/        # código fuente
├── install.sh                                # instala los zips
└── dev-install.sh                            # instala el código fuente
```

## Instalar (por ejemplo desde un USB)

```bash
./install.sh
```

El script instala o actualiza los paquetes y reinicia `plasmashell`.
Después agregá los widgets desde **Clic derecho en el panel → Agregar widgets**
o **Editar panel → Agregar widgets**.

Instalación manual equivalente:

```bash
kpackagetool6 -t Plasma/Applet -i packages/breeze-10-applets-digitalclock-1.2.5.zip
kpackagetool6 -t Plasma/Applet -i packages/breeze-10-applets-notifications-1.0.0.zip
kpackagetool6 -t Plasma/Applet -i packages/breeze-10-applets-overview-1.0.0.zip
kpackagetool6 -t Plasma/Applet -i packages/breeze-10-applets-search-1.0.0.zip
kpackagetool6 -t Plasma/Applet -i packages/breeze-10-applets-showdesktop-1.2.5.zip
```

Para dejar el panel como en Windows 10, ubicá **Search** y **Task View**
entre el lanzador de aplicaciones y el gestor de tareas con solo iconos, y
**Notifications** entre **Digital Clock** y **Show Desktop**.

Usá `-u` en lugar de `-i` si el applet ya está instalado y querés actualizarlo.

## Desarrollo

```bash
./dev-install.sh
```

Copia las carpetas `org.kde.windowsmodern.*` a
`~/.local/share/plasma/plasmoids/` y reinicia `plasmashell`. Para volver a
empaquetar después de editar:

```bash
zip -qr9 packages/breeze-10-applets-digitalclock-<versión>.zip \
    org.kde.windowsmodern.digitalclock
```

Requisitos: Plasma 6, `kpackagetool6` (paquete `kf6-kpackage` en Fedora) y
`gdbus` (paquete `glib2`), que usan **Search** y **Task View** para invocar
KRunner y la vista general de KWin por D-Bus.
