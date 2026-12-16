/*
    SPDX-FileCopyrightText: 2026 Jeysef <jeysef@users.noreply.github.com>

    SPDX-License-Identifier: GPL-2.0-or-later

    Windows 10 style Task View button for the panel: shows KWin's overview
    (all virtual desktops and open windows) on click.
*/

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.constraintHints: Plasmoid.CanFillArea
    Plasmoid.icon: root.iconName
    Plasmoid.title: i18nd("plasma_applet_org.kde.windowsmodern.overview", "Task view")
    Plasmoid.onActivated: root.showOverview()

    // Configurable from the "Icon" page; the default keeps the layered
    // windows look of the Windows 10 task view button.
    readonly property string iconName: Plasmoid.configuration.icon || "format-line-spacing-triple-symbolic"

    toolTipMainText: Plasmoid.title
    toolTipSubText: i18nd("plasma_applet_org.kde.windowsmodern.overview", "Show the overview")

    // Match an icons-only task manager button: its length is the panel
    // thickness plus the icon spacing, so panel items keep uniform spacing.
    readonly property bool vertical: Plasmoid.location === PlasmaCore.Types.LeftEdge
            || Plasmoid.location === PlasmaCore.Types.RightEdge
    readonly property int cellLength: (root.vertical ? root.width : root.height)
            + 2 * Kirigami.Units.smallSpacing

    Layout.minimumWidth: root.vertical ? Kirigami.Units.iconSizes.large : root.cellLength
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: root.vertical ? Number.POSITIVE_INFINITY : root.cellLength
    Layout.minimumHeight: root.vertical ? root.cellLength : Kirigami.Units.iconSizes.large
    Layout.preferredHeight: Layout.minimumHeight
    Layout.maximumHeight: root.vertical ? root.cellLength : Number.POSITIVE_INFINITY

    // The icons-only task manager fills the panel thickness; do the same so
    // both use the same cell dimensions and padding.
    Layout.fillWidth: root.vertical
    Layout.fillHeight: !root.vertical

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            if (data["exit code"] !== 0) {
                console.warn("Overview D-Bus call failed:", data["stderr"]);
            }
            disconnectSource(sourceName);
        }

        function run(command) {
            connectSource(command);
        }
    }

    function showOverview() {
        // There is no public KWin D-Bus method for the overview, so trigger
        // the same global shortcut that Meta+W uses.
        executable.run("gdbus call --session --dest org.kde.kglobalaccel --object-path /component/kwin --method org.kde.kglobalaccel.Component.invokeShortcut Overview");
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        activeFocusOnTab: true

        onClicked: root.showOverview()

        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Space:
            case Qt.Key_Enter:
            case Qt.Key_Return:
            case Qt.Key_Select:
                root.showOverview();
                event.accepted = true;
                break;
            }
        }

        Accessible.name: root.toolTipMainText
        Accessible.description: root.toolTipSubText
        Accessible.role: Accessible.Button

        Kirigami.Icon {
            anchors.centerIn: parent
            // Keep the glyph in line with the notifications button rather
            // than with the larger application icons of the task manager.
            width: Kirigami.Units.iconSizes.medium
            height: width
            roundToIconSize: false
            source: root.iconName
            active: mouseArea.containsMouse || mouseArea.containsPress
        }
    }
}
