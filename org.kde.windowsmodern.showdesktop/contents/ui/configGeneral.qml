/*
    SPDX-FileCopyrightText: 2026 Jeysef

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCMUtils
import org.kde.kirigami as Kirigami

KCMUtils.SimpleKCM {
    id: generalPage

    property alias cfg_lineOffset: offsetSpinBox.value
    // Kept so the stored value survives when this page is applied; there is
    // no control for it yet.
    property string cfg_edgeColor

    Kirigami.FormLayout {
        QQC2.SpinBox {
            id: offsetSpinBox
            Kirigami.FormData.label: i18n("Edge gap:")
            from: 3
            to: 24
            stepSize: 1
            textFromValue: (value, locale) => value + " px"
            valueFromText: (text, locale) => parseInt(text) || 6
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 18
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            text: i18n("Distance between the panel edge and the show-desktop line. The line itself is 1 pixel wide, and the clickable area is never narrower than 5 pixels.")
        }
    }
}
