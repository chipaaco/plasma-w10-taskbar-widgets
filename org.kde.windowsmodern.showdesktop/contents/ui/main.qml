/*
    SPDX-FileCopyrightText: 2014 Ashish Madeti <ashishmadeti@gmail.com>
    SPDX-FileCopyrightText: 2016 Kai Uwe Broulik <kde@privatebroulik.de>
    SPDX-FileCopyrightText: 2019 Chris Holland <zrenfire@gmail.com>
    SPDX-FileCopyrightText: 2022 ivan (@ratijas) tkachenko <me@ratijas.tk>

    SPDX-License-Identifier: GPL-2.0-or-later

    Simplified fork of org.kde.plasma.win7showdesktop for the Windows
    Modern theme. Removes command/mousewheel/peek-on-hover features;
    keeps the thin sliver rendering. Uses KWin's show-desktop mode (the
    same state as Win+D) rather than minimizing windows one by one.
*/

import QtQuick 2.15
import QtQuick.Layouts 1.3

import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    toolTipSubText: activeController.description

    Plasmoid.icon: "transform-move"
    Plasmoid.title: activeController.title
    Plasmoid.onActivated: activeController.toggle()

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    Layout.minimumWidth: Kirigami.Units.iconSizes.medium
    Layout.minimumHeight: Kirigami.Units.iconSizes.medium

    // Plasma cannot reliably hit-test a strip narrower than 5 px, so the
    // clickable width never goes below this. The visible line sits
    // lineOffset px from the panel edge and the applet grows with it so the
    // line always stays inside the clickable strip.
    readonly property int minimumSliverWidth: 5
    readonly property int lineOffset: Math.max(3, Plasmoid.configuration.lineOffset || 6)
    readonly property int sliverWidth: Math.max(minimumSliverWidth, lineOffset)

    Layout.maximumWidth: vertical ? Layout.minimumWidth : sliverWidth
    Layout.maximumHeight: vertical ? sliverWidth : Layout.minimumHeight

    Layout.preferredWidth: Layout.maximumWidth
    Layout.preferredHeight: Layout.maximumHeight

    Plasmoid.constraintHints: Plasmoid.CanFillArea

    readonly property bool inPanel: [PlasmaCore.Types.TopEdge, PlasmaCore.Types.RightEdge, PlasmaCore.Types.BottomEdge, PlasmaCore.Types.LeftEdge]
            .includes(Plasmoid.location)

    readonly property bool horizontal: Plasmoid.location === PlasmaCore.Types.TopEdge || Plasmoid.location === PlasmaCore.Types.BottomEdge
    readonly property bool vertical: Plasmoid.location === PlasmaCore.Types.RightEdge || Plasmoid.location === PlasmaCore.Types.LeftEdge

    readonly property Controller activeController: showDesktopController

    ShowDesktopController {
        id: showDesktopController
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        anchors.rightMargin: -panelMargins.panelEdgeMargin

        activeFocusOnTab: true
        hoverEnabled: true

        PanelMargins {
            id: panelMargins
        }

        onClicked: Plasmoid.activated();

        Keys.onPressed: {
            switch (event.key) {
            case Qt.Key_Space:
            case Qt.Key_Enter:
            case Qt.Key_Return:
            case Qt.Key_Select:
                Plasmoid.activated();
                break;
            }
        }

        Accessible.name: Plasmoid.title
        Accessible.description: toolTipSubText
        Accessible.role: Accessible.Button

        Kirigami.Icon {
            anchors.fill: parent
            active: mouseArea.containsMouse || activeController.active
            visible: Plasmoid.containment.corona.editMode
            source: Plasmoid.icon
        }

        DropArea {
            anchors.fill: parent
            onEntered: activateTimer.start()
            onExited: activateTimer.stop()
        }

        Timer {
            id: activateTimer
            interval: 250
            onTriggered: Plasmoid.activated()
        }

        // Windows 10 show-desktop: a thin vertical line is always visible at
        // the edge of the sliver and brightens on hover. (Windows 11 instead
        // faded a short, centered line in only while hovering.)
        // The line is drawn lineOffset px from the panel edge inside the
        // clickable strip, so the button looks as wide as the configured gap
        // while the applet itself never gets narrower than 5 px.
        Rectangle {
            id: edgeLine
            width: horizontal ? 1 : parent.width
            height: horizontal ? parent.height : 1
            x: horizontal ? parent.width - lineOffset : 0
            y: horizontal ? 0 : parent.height - lineOffset
            color: Plasmoid.configuration.edgeColor || Kirigami.Theme.textColor
            opacity: (mouseArea.containsMouse || mouseArea.containsPress) ? 1.0 : 0.45
            Behavior on opacity { OpacityAnimator { duration: Kirigami.Units.shortDuration; easing.type: Easing.InOutQuad } }
        }

        PlasmaCore.ToolTipArea {
            id: toolTip
            anchors.fill: parent
            mainText: Plasmoid.title
            subText: toolTipSubText
            textFormat: Text.PlainText
        }
    }
}
