/*
    SPDX-FileCopyrightText: 2018-2019 Kai Uwe Broulik <kde@privat.broulik.de>
    SPDX-FileCopyrightText: 2026 Jeysef

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

MouseArea {
    id: compactRoot

    required property PlasmoidItem plasmoidItem

    implicitWidth: Kirigami.Units.iconSizes.medium
    implicitHeight: Kirigami.Units.iconSizes.medium

    Layout.minimumWidth: implicitWidth
    Layout.minimumHeight: implicitHeight
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    hoverEnabled: true
    activeFocusOnTab: true

    property bool wasExpanded: false

    onPressed: wasExpanded = compactRoot.plasmoidItem.expanded
    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton) {
            compactRoot.plasmoidItem.toggleDoNotDisturb();
        } else {
            compactRoot.plasmoidItem.expanded = !compactRoot.wasExpanded;
        }
    }

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Enter:
        case Qt.Key_Return:
        case Qt.Key_Select:
            compactRoot.plasmoidItem.expanded = !compactRoot.plasmoidItem.expanded;
            event.accepted = true;
            break;
        }
    }

    Accessible.name: compactRoot.plasmoidItem.toolTipMainText
    Accessible.description: compactRoot.plasmoidItem.toolTipSubText
    Accessible.role: Accessible.Button

    Kirigami.Icon {
        id: notificationIcon
        anchors.centerIn: parent
        // Breeze's viewlog-symbolic has generous padding inside its viewBox:
        // drawing it at the full panel cell keeps the glyph legible.
        width: Math.round(Math.min(parent.width, parent.height) * 1)
        height: width
        roundToIconSize: false
        source: "viewlog-symbolic"
        active: compactRoot.containsMouse
        opacity: compactRoot.plasmoidItem.inhibited ? 0.55 : 1

        Behavior on opacity {
            OpacityAnimator {
                duration: Kirigami.Units.shortDuration
                easing.type: Easing.InOutQuad
            }
        }
    }

    // Unread notification count.
    Rectangle {
        id: countBadge

        readonly property int count: compactRoot.plasmoidItem.unreadCount
        readonly property int diameter: Math.max(12, Math.round(notificationIcon.width * 0.5))

        visible: count > 0 && !compactRoot.plasmoidItem.inhibited
        anchors {
            right: notificationIcon.right
            bottom: notificationIcon.bottom
            rightMargin: 0
            bottomMargin: 0
        }
        width: Math.max(diameter, badgeLabel.implicitWidth + Math.round(diameter * 0.45))
        height: diameter
        radius: height / 2
        color: Kirigami.Theme.highlightColor

        Text {
            id: badgeLabel
            anchors.centerIn: parent
            text: countBadge.count
            color: Kirigami.Theme.highlightedTextColor
            font.family: Kirigami.Theme.smallFont.family
            font.pixelSize: Math.round(countBadge.height * 0.62)
            font.weight: Font.DemiBold
            renderType: Text.QtRendering
        }
    }

    // Do not disturb indicator.
    Kirigami.Icon {
        visible: compactRoot.plasmoidItem.inhibited
        anchors {
            right: parent.right
            bottom: parent.bottom
        }
        width: Kirigami.Units.iconSizes.small
        height: width
        source: "notifications-disabled-symbolic"
        active: compactRoot.containsMouse
    }
}
