/*
    SPDX-FileCopyrightText: 2026 Daniel Tossutti <169686750+chipaaco@users.noreply.github.com>

    SPDX-License-Identifier: MIT

    Windows 10 style Task View button for the panel: shows KWin's overview
    (all virtual desktops and open windows) on click. The tooltip reports the
    current virtual desktop and the mouse wheel switches between desktops.
*/

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.constraintHints: Plasmoid.CanFillArea
    Plasmoid.icon: root.iconName
    Plasmoid.title: i18nd("plasma_applet_org.kde.windowsmodern.overview", "Task view")
    Plasmoid.onActivated: root.showOverview()

    // Configurable from the "Icon" page; defaults to the Breeze virtual
    // desktops glyph.
    readonly property string iconName: Plasmoid.configuration.icon || "virtual-desktops-symbolic"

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

    readonly property int desktopCount: virtualDesktopInfo.numberOfDesktops
    readonly property int currentDesktopIndex: root.desktopIndexFor(virtualDesktopInfo.currentDesktop)
    readonly property string currentDesktopLabel: {
        const index = root.currentDesktopIndex;
        if (index < 0) {
            return "";
        }
        const name = virtualDesktopInfo.desktopNames[index];
        return name && name.length > 0
                ? name
                : i18nd("plasma_applet_org.kde.windowsmodern.overview", "Desktop %1", index + 1);
    }
    property int wheelDelta: 0

    TaskManager.VirtualDesktopInfo {
        id: virtualDesktopInfo
    }

    // The shell only wraps applets that use the compact representation, so
    // the full-representation button provides its own tooltip.
    toolTipMainText: root.currentDesktopLabel || Plasmoid.title
    toolTipSubText: ""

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

    function desktopIndexFor(desktopId) {
        const ids = virtualDesktopInfo.desktopIds;
        for (let i = 0; i < ids.length; ++i) {
            if (String(ids[i]) === String(desktopId)) {
                return i;
            }
        }
        return -1;
    }

    function switchDesktop(offset) {
        const count = root.desktopCount;
        if (count < 2 || offset === 0 || root.currentDesktopIndex < 0) {
            return;
        }

        let target = root.currentDesktopIndex + offset;
        if (virtualDesktopInfo.navigationWrappingAround) {
            target = ((target % count) + count) % count;
        } else {
            target = Math.max(0, Math.min(count - 1, target));
        }
        if (target === root.currentDesktopIndex) {
            return;
        }

        const desktopId = String(virtualDesktopInfo.desktopIds[target]);
        // KWin exposes the current virtual desktop as a writable D-Bus property.
        executable.run("gdbus call --session --dest org.kde.KWin --object-path /VirtualDesktopManager --method org.freedesktop.DBus.Properties.Set org.kde.KWin.VirtualDesktopManager current \"<'" + desktopId + "'>\"");
    }

    Timer {
        id: tooltipShowTimer
        interval: Kirigami.Units.toolTipDelay
        repeat: false
        onTriggered: {
            if (mouseArea.containsMouse) {
                tooltipDialog.visible = true;
            }
        }
    }

    // A Dock-type window stays above the panel while KWin elevates docks
    // during desktop switch animations, unlike a role-tooltip surface.
    PlasmaCore.Dialog {
        id: tooltipDialog
        type: PlasmaCore.Dialog.Dock
        flags: Qt.WindowDoesNotAcceptFocus
        location: Plasmoid.location
        visualParent: root
        visible: false

        mainItem: Item {
            id: tooltipContent
            implicitWidth: tooltipLayout.implicitWidth + Kirigami.Units.largeSpacing * 2
            implicitHeight: tooltipLayout.implicitHeight + Kirigami.Units.largeSpacing * 2
            width: implicitWidth
            height: implicitHeight

            LayoutMirroring.enabled: Application.layoutDirection === Qt.RightToLeft
            LayoutMirroring.childrenInherit: true

            Kirigami.Theme.colorSet: Kirigami.Theme.Window
            Kirigami.Theme.inherit: false

            RowLayout {
                id: tooltipLayout
                anchors.centerIn: parent
                spacing: Kirigami.Units.gridUnit

                ColumnLayout {
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 20
                    spacing: 0

                    Kirigami.Heading {
                        level: 3
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        wrapMode: Text.Wrap
                        text: root.currentDesktopLabel
                        textFormat: Text.PlainText
                    }
                }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        activeFocusOnTab: true

        onContainsMouseChanged: {
            if (containsMouse) {
                tooltipShowTimer.restart();
            } else {
                tooltipShowTimer.stop();
                tooltipDialog.visible = false;
            }
        }

        onPressed: {
            tooltipShowTimer.stop();
            tooltipDialog.visible = false;
        }

        onClicked: root.showOverview()

        onWheel: wheel => {
            // One wheel notch is 120 units; accumulate for smooth trackpads.
            root.wheelDelta += wheel.angleDelta.y || wheel.angleDelta.x;

            let notches = 0;
            while (root.wheelDelta >= 120) {
                root.wheelDelta -= 120;
                notches++;
            }
            while (root.wheelDelta <= -120) {
                root.wheelDelta += 120;
                notches--;
            }

            if (notches !== 0) {
                root.wheelDelta = 0;
                // Scrolling down goes to the next desktop, like the pager.
                root.switchDesktop(-notches);
            }
        }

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

        Accessible.name: Plasmoid.title
        Accessible.description: root.currentDesktopLabel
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
