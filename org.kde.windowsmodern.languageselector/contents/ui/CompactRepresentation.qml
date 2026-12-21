/*
    SPDX-FileCopyrightText: 2026 Daniel Tossutti <169686750+chipaaco@users.noreply.github.com>

    SPDX-License-Identifier: MIT

    Windows 10 style compact representation: only a centered uppercase
    language label, using the system font and filling the panel thickness.
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: compactRoot

    required property PlasmoidItem plasmoidItem

    readonly property bool vertical: Plasmoid.location === PlasmaCore.Types.LeftEdge
            || Plasmoid.location === PlasmaCore.Types.RightEdge

    readonly property int cellWidth: Math.ceil(labelMetrics.advanceWidth)
    property int wheelDelta: 0

    readonly property font panelFont: {
        let f = Qt.font({
            family: Kirigami.Theme.defaultFont.family,
            weight: Kirigami.Theme.defaultFont.weight,
            italic: Kirigami.Theme.defaultFont.italic
        });
        if (Kirigami.Theme.defaultFont.pointSize > 0) {
            f.pointSize = Math.round(Kirigami.Theme.defaultFont.pointSize * 0.9);
        } else if (Kirigami.Theme.defaultFont.pixelSize > 0) {
            f.pixelSize = Math.round(Kirigami.Theme.defaultFont.pixelSize * 0.9);
        }
        return f;
    }

    implicitWidth: compactRoot.vertical ? Kirigami.Units.iconSizes.medium : compactRoot.cellWidth
    implicitHeight: compactRoot.vertical ? compactRoot.cellWidth : Kirigami.Units.iconSizes.medium

    Layout.fillWidth: compactRoot.vertical
    Layout.fillHeight: !compactRoot.vertical
    Layout.minimumWidth: compactRoot.vertical ? 0 : compactRoot.cellWidth
    Layout.preferredWidth: compactRoot.vertical ? Kirigami.Units.iconSizes.medium : compactRoot.cellWidth
    Layout.maximumWidth: compactRoot.vertical ? Number.POSITIVE_INFINITY : compactRoot.cellWidth
    Layout.minimumHeight: compactRoot.vertical ? compactRoot.cellWidth : 0
    Layout.preferredHeight: compactRoot.vertical ? compactRoot.cellWidth : Kirigami.Units.iconSizes.medium
    Layout.maximumHeight: compactRoot.vertical ? compactRoot.cellWidth : Number.POSITIVE_INFINITY

    Accessible.name: compactRoot.plasmoidItem.toolTipMainText
    Accessible.description: compactRoot.plasmoidItem.toolTipSubText
    Accessible.role: Accessible.Button

    TextMetrics {
        id: labelMetrics
        font: compactRoot.panelFont
        text: "SHA"
    }

    Text {
        id: languageText
        anchors.centerIn: parent
        text: compactRoot.plasmoidItem.languageLabel
        font: compactRoot.panelFont
        color: Kirigami.Theme.textColor
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        textFormat: Text.PlainText
    }

    MouseArea {
        id: wheelArea
        anchors.fill: parent
        hoverEnabled: true
        activeFocusOnTab: true

        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
                compactRoot.plasmoidItem.expanded = !compactRoot.plasmoidItem.expanded;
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

        onWheel: wheel => {
            // One wheel notch is 120 units; accumulate for smooth trackpads.
            compactRoot.wheelDelta += wheel.angleDelta.y || wheel.angleDelta.x;

            let steps = 0;
            while (compactRoot.wheelDelta >= 120) {
                compactRoot.wheelDelta -= 120;
                steps--;
            }
            while (compactRoot.wheelDelta <= -120) {
                compactRoot.wheelDelta += 120;
                steps++;
            }

            if (steps !== 0) {
                compactRoot.wheelDelta = 0;
                compactRoot.plasmoidItem.cycleInputMethod(steps);
            }
            wheel.accepted = true;
        }
    }
}
