/*
    SPDX-FileCopyrightText: 2018-2019 Kai Uwe Broulik <kde@privat.broulik.de>
    SPDX-FileCopyrightText: 2026 Jeysef

    SPDX-License-Identifier: GPL-2.0-or-later

    Notification history applet with the same behaviour as Plasma's
    Notifications widget, but using the Breeze "viewlog-symbolic" icon in
    the panel.
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQml

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.clock as PlasmaClock
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils
import org.kde.config as KConfig
import org.kde.notificationmanager as NotificationManager

PlasmoidItem {
    id: root

    readonly property int unreadCount: Math.min(99, historyModel.unreadNotificationsCount)
    readonly property bool serviceUnavailable: !NotificationManager.Server.valid

    // Re-evaluated once a minute so do-not-disturb timeouts end on their own.
    readonly property bool inhibited: {
        const now = clock.dateTime.getTime();

        if (root.serviceUnavailable) {
            return false;
        }

        const inhibitedUntil = notificationSettings.notificationsInhibitedUntil;
        if (!isNaN(inhibitedUntil.getTime()) && now < inhibitedUntil.getTime()) {
            return true;
        }

        if (notificationSettings.notificationsInhibitedByApplication) {
            return true;
        }

        if (notificationSettings.inhibitNotificationsWhenFullscreen && notificationSettings.fullscreenFocused) {
            return true;
        }

        if (notificationSettings.inhibitNotificationsWhenScreensMirrored && notificationSettings.screensMirrored) {
            return true;
        }

        return false;
    }

    toolTipMainText: i18nd("plasma_applet_org.kde.plasma.notifications", "Notifications")
    toolTipSubText: {
        if (root.serviceUnavailable) {
            return i18nd("plasma_applet_org.kde.plasma.notifications", "Notification service not available");
        }

        const lines = [];

        if (historyModel.unreadNotificationsCount > 0) {
            lines.push(i18ndp("plasma_applet_org.kde.plasma.notifications", "%1 unread notification", "%1 unread notifications", historyModel.unreadNotificationsCount));
        }

        if (root.inhibited) {
            lines.push(i18nd("plasma_applet_org.kde.plasma.notifications", "Do not disturb mode active; middle-click to exit"));
        } else {
            if (lines.length === 0) {
                lines.push(i18nd("plasma_applet_org.kde.plasma.notifications", "No unread notifications"));
            }
            lines.push(i18nd("plasma_applet_org.kde.plasma.notifications", "Middle-click to enter do not disturb mode"));
        }

        return lines.join("\n");
    }

    // Even though the icon is drawn by CompactRepresentation, keep this in
    // sync so it is correct in other contexts (e.g. while dragging).
    Plasmoid.icon: "viewlog-symbolic"

    switchWidth: Kirigami.Units.gridUnit * 14
    switchHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? 1 : Kirigami.Units.gridUnit * 10

    onExpandedChanged: expanded => {
        if (expanded) {
            return;
        }

        historyModel.lastRead = undefined; // reset to now
        historyModel.collapseAllGroups();
    }

    compactRepresentation: CompactRepresentation {
        plasmoidItem: root
    }

    fullRepresentation: FullRepresentation {
        appletInterface: root
        notificationSettings: notificationSettings
        clearHistoryAction: clearHistory
        historyModel: historyModel
    }

    PlasmaClock.Clock {
        id: clock
    }

    NotificationManager.Settings {
        id: notificationSettings
    }

    NotificationManager.Notifications {
        id: historyModel
        showExpired: true
        showDismissed: true
        showJobs: notificationSettings.jobsInNotifications
        sortMode: NotificationManager.Notifications.SortByDate
        groupMode: NotificationManager.Notifications.GroupApplicationsFlat
        groupLimit: 2
        expandUnread: true
        ignoreBlacklistDuringInhibition: true
        blacklistedDesktopEntries: notificationSettings.historyBlacklistedApplications
        blacklistedNotifyRcNames: notificationSettings.historyBlacklistedServices
        urgencies: {
            let urgencies = NotificationManager.Notifications.CriticalUrgency
                          | NotificationManager.Notifications.NormalUrgency;
            if (notificationSettings.lowPriorityHistory) {
                urgencies |= NotificationManager.Notifications.LowUrgency;
            }
            return urgencies;
        }

        onCountChanged: {
            if (count === 0) {
                root.closePlasmoid();
            }
        }
    }

    function closePlasmoid(): void {
        if (root.hideOnWindowDeactivate && !(root.width > root.switchWidth && root.height > root.switchHeight)) {
            root.expanded = false;
        }
    }

    function revokeInhibitions(): void {
        notificationSettings.notificationsInhibitedUntil = undefined;
        notificationSettings.revokeApplicationInhibitions();
        notificationSettings.fullscreenFocused = false;
        // Overrules the current mirrored screen setup; it updates again when
        // the screen configuration changes.
        notificationSettings.screensMirrored = false;
        notificationSettings.save();
    }

    function setInhibitedUntil(date: date): void {
        notificationSettings.notificationsInhibitedUntil = date;
        notificationSettings.save();
    }

    function toggleDoNotDisturb(): void {
        if (root.serviceUnavailable) {
            return;
        }

        if (root.inhibited) {
            root.revokeInhibitions();
        } else {
            // Effectively "in a year" is "until manually disabled".
            const date = new Date();
            date.setFullYear(date.getFullYear() + 1);
            root.setInhibitedUntil(date);
        }
    }

    PlasmaCore.Action {
        id: clearHistory
        text: i18nd("plasma_applet_org.kde.plasma.notifications", "Clear All Notifications")
        icon.name: "edit-clear-history"
        visible: historyModel.expiredNotificationsCount > 0
        onTriggered: {
            historyModel.clear(NotificationManager.Notifications.ClearExpired);
            // clear is async
            historyModel.countChanged.connect(closeWhenCleared);
        }

        function closeWhenCleared(): void {
            if (historyModel.count === 0) {
                root.closePlasmoid();
            }
            historyModel.countChanged.disconnect(closeWhenCleared);
        }
    }

    PlasmaCore.Action {
        id: configureAction
        text: i18nd("plasma_applet_org.kde.plasma.notifications", "&Configure Event Notifications and Actions…")
        icon.name: "configure"
        visible: KConfig.KAuthorized.authorizeControlModule("kcm_notifications");
        onTriggered: KCMUtils.KCMLauncher.openSystemSettings("kcm_notifications")
    }

    Plasmoid.contextualActions: [
        clearHistory
    ]

    Component.onCompleted: {
        // The applet's own config dialog has nothing in it, so make the
        // header's "Configure" button open the KCM instead, like the
        // Notifications applet does.
        Plasmoid.setInternalAction("configure", configureAction);
    }
}
