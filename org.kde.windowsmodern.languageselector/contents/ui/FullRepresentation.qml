/*
    SPDX-FileCopyrightText: 2026 Daniel Tossutti <169686750+chipaaco@users.noreply.github.com>

    SPDX-License-Identifier: MIT

    Expanded representation following the structure of stock Plasma applets:
    a PlasmoidHeading with title, configure and pin actions, and a list of
    input methods using ItemDelegate rows.
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

PlasmaExtras.Representation {
    id: fullRoot

    required property PlasmoidItem plasmoidItem

    readonly property var configureAction: Plasmoid.internalAction("configure")

    readonly property real popupHeight: Math.max(
        Kirigami.Units.gridUnit * 8,
        Math.min(
            Kirigami.Units.gridUnit * 22,
            headerHeading.implicitHeight
                + methodsList.topMargin + methodsList.contentHeight + methodsList.bottomMargin
        )
    )

    Layout.minimumWidth: Kirigami.Units.gridUnit * 16
    Layout.preferredWidth: Kirigami.Units.gridUnit * 16
    Layout.maximumWidth: Kirigami.Units.gridUnit * 16
    Layout.minimumHeight: popupHeight
    Layout.preferredHeight: popupHeight
    Layout.maximumHeight: popupHeight

    collapseMarginsHint: true

    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    Kirigami.Theme.inherit: false

    Connections {
        target: fullRoot.plasmoidItem

        function onExpandedChanged() {
            if (fullRoot.plasmoidItem.expanded) {
                fullRoot.plasmoidItem.refreshAvailableInputMethods();
                methodsList.positionViewAtBeginning();
            }
        }
    }

    header: PlasmaExtras.PlasmoidHeading {
        id: headerHeading

        contentItem: RowLayout {
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Heading {
                Layout.fillWidth: true
                level: 1
                text: Plasmoid.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
            }

            PlasmaComponents3.ToolButton {
                id: configureButton

                visible: fullRoot.configureAction !== null && fullRoot.configureAction.visible
                enabled: fullRoot.configureAction !== null && fullRoot.configureAction.enabled
                icon.name: "configure"
                display: T.AbstractButton.IconOnly
                text: fullRoot.configureAction?.text ?? ""

                KeyNavigation.down: methodsList
                KeyNavigation.right: pinButton

                onClicked: fullRoot.configureAction?.trigger()

                PlasmaComponents3.ToolTip {
                    text: configureButton.text
                }
            }

            PlasmaComponents3.ToolButton {
                id: pinButton

                checkable: true
                checked: Plasmoid.configuration.pin
                icon.name: "window-pin"
                display: T.AbstractButton.IconOnly
                text: i18nd("plasma_applet_org.kde.windowsmodern.languageselector", "Keep Open")

                KeyNavigation.down: methodsList
                KeyNavigation.left: configureButton

                onToggled: Plasmoid.configuration.pin = checked

                PlasmaComponents3.ToolTip {
                    text: pinButton.text
                }
            }
        }
    }

    PlasmaComponents3.ScrollView {
        id: scrollView
        anchors.fill: parent
        background: null

        // Keep the scrollbar out of the layout to avoid a binding loop with popupHeight.
        leftPadding: 0
        rightPadding: 0

        PlasmaComponents3.ScrollBar.horizontal.policy: PlasmaComponents3.ScrollBar.AlwaysOff

        contentItem: ListView {
            id: methodsList
            width: scrollView.availableWidth
            clip: true
            model: fullRoot.plasmoidItem.inputMethodItems
            spacing: Kirigami.Units.smallSpacing
            topMargin: Kirigami.Units.smallSpacing
            bottomMargin: Kirigami.Units.largeSpacing
            leftMargin: Kirigami.Units.smallSpacing * 2
            rightMargin: Kirigami.Units.smallSpacing * 2
            boundsBehavior: Flickable.StopAtBounds

            delegate: PlasmaComponents3.ItemDelegate {
                id: methodDelegate

                required property var modelData

                readonly property bool isCurrentMethod: methodDelegate.modelData.name === fullRoot.plasmoidItem.inputMethodName
                readonly property string nativeName: fullRoot.plasmoidItem.nativeNameForInputMethod(methodDelegate.modelData)

                width: ListView.view.width - ListView.view.leftMargin - ListView.view.rightMargin
                leftPadding: Kirigami.Units.largeSpacing
                rightPadding: Kirigami.Units.largeSpacing
                topPadding: Kirigami.Units.smallSpacing
                bottomPadding: Kirigami.Units.smallSpacing
                hoverEnabled: true

                text: methodDelegate.modelData.displayName || methodDelegate.modelData.name
                Accessible.name: methodDelegate.text
                Accessible.description: fullRoot.plasmoidItem.labelForInputMethod(methodDelegate.modelData.name)

                onClicked: fullRoot.plasmoidItem.selectInputMethod(methodDelegate.modelData.name)

                contentItem: RowLayout {
                    spacing: Kirigami.Units.largeSpacing

                    PlasmaComponents3.Label {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.minimumWidth: Math.round(Kirigami.Units.gridUnit * 2.25)
                        text: fullRoot.plasmoidItem.labelForInputMethod(methodDelegate.modelData.name)
                        font.weight: Font.DemiBold
                        opacity: 0.8
                        textFormat: Text.PlainText
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: methodDelegate.modelData.displayName || methodDelegate.modelData.name
                            font.weight: methodDelegate.isCurrentMethod ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            visible: text.length > 0 && text !== methodDelegate.modelData.displayName
                            text: methodDelegate.nativeName
                            font: Kirigami.Theme.smallFont
                            opacity: 0.7
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                    }

                    Kirigami.Icon {
                        visible: methodDelegate.isCurrentMethod
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                        Layout.preferredHeight: Layout.preferredWidth
                        source: "checkmark"
                        roundToIconSize: false
                    }
                }
            }

            PlasmaExtras.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.gridUnit * 4
                visible: methodsList.count === 0
                iconName: "input-keyboard"
                text: i18nd("plasma_applet_org.kde.windowsmodern.languageselector", "No input methods available")
            }
        }
    }
}
