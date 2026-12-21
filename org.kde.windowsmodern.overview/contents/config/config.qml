/*
    SPDX-FileCopyrightText: 2026 Daniel Tossutti <169686750+chipaaco@users.noreply.github.com>

    SPDX-License-Identifier: MIT
*/

import QtQuick

import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Icon")
        icon: "preferences-desktop"
        source: "configGeneral.qml"
    }
}
