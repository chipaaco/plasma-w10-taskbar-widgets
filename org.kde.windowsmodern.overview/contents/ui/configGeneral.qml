/*
    SPDX-FileCopyrightText: 2026 Daniel Tossutti <169686750+chipaaco@users.noreply.github.com>

    SPDX-License-Identifier: MIT

    Experimental page: lets the icon used by the panel button be changed
    without rebuilding the widget.
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.iconthemes as KIconThemes
import org.kde.kcmutils as KCMUtils
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

KCMUtils.SimpleKCM {
    id: generalPage

    property string cfg_icon: Plasmoid.configuration.icon
    readonly property string defaultIcon: "virtual-desktops-symbolic"

    function setIcon(name) {
        generalPage.cfg_icon = name || generalPage.defaultIcon;
        // Restore the binding the user breaks by typing in the text field.
        iconNameField.text = Qt.binding(() => generalPage.cfg_icon);
    }

    KIconThemes.IconDialog {
        id: iconDialog
        onIconNameChanged: iconName => generalPage.setIcon(iconName)
    }

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18n("Icon:")

            Kirigami.Icon {
                Layout.preferredWidth: Kirigami.Units.iconSizes.large
                Layout.preferredHeight: Layout.preferredWidth
                roundToIconSize: false
                source: generalPage.cfg_icon || generalPage.defaultIcon
            }

            QQC2.Button {
                text: i18n("Choose…")
                icon.name: "document-open-folder"
                onClicked: iconDialog.open()
            }
        }

        QQC2.TextField {
            id: iconNameField
            Layout.fillWidth: true
            Kirigami.FormData.label: i18n("Icon name:")
            text: generalPage.cfg_icon
            placeholderText: generalPage.defaultIcon
            onTextEdited: generalPage.cfg_icon = text
        }

        QQC2.Button {
            text: i18n("Restore default")
            icon.name: "edit-undo"
            enabled: generalPage.cfg_icon !== generalPage.defaultIcon
            onClicked: generalPage.setIcon(generalPage.defaultIcon)
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            text: i18n("Experimental: overrides the Breeze icon of the button. The change is applied when you press Apply.")
        }
    }
}
