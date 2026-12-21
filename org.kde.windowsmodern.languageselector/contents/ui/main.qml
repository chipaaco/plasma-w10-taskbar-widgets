/*
    SPDX-FileCopyrightText: 2026 Daniel Tossutti <169686750+chipaaco@users.noreply.github.com>

    SPDX-License-Identifier: MIT

    Windows 10 style taskbar language selector backed by Fcitx 5.
*/

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.config as KConfig
import org.kde.kcmutils as KCMUtils
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    readonly property string remoteCommand: "fcitx5-remote -n"
    readonly property string hotkeyCommand: "gdbus call --session --dest org.fcitx.Fcitx5 --object-path /controller --method org.fcitx.Fcitx.Controller1.GetConfig \"fcitx://config/global\""

    property string inputMethodName: ""
    readonly property string languageLabel: root.labelForInputMethod(root.inputMethodName)
    property string changeShortcut: "Ctrl+Space"
    property bool shortcutLoaded: false
    property var availableInputMethods: []
    property var inputMethodItems: []
    property bool methodsPending: false
    property bool methodsLoaded: false
    property string activeMethodsCommand: ""
    property bool reloadAttempted: false
    property int pendingCycleSteps: 0
    property string pendingInputMethodName: ""
    property string desiredInputMethodName: ""

    readonly property bool kcmAuthorized: KConfig.KAuthorized.authorizeControlModule("kcm_fcitx5")

    preferredRepresentation: compactRepresentation
    hideOnWindowDeactivate: !Plasmoid.configuration.pin

    onExpandedChanged: {
        suppressPolling(300);
    }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.constraintHints: Plasmoid.CanFillArea
    Plasmoid.icon: "input-keyboard"
    Plasmoid.title: i18nd("plasma_applet_org.kde.windowsmodern.languageselector", "Language selector")

    toolTipMainText: root.languageLabel
    toolTipSubText: i18nd("plasma_applet_org.kde.windowsmodern.languageselector", "Switch language: %1", root.changeShortcut)

    compactRepresentation: CompactRepresentation {
        plasmoidItem: root
    }

    fullRepresentation: FullRepresentation {
        plasmoidItem: root
    }

    PlasmaCore.Action {
        id: configureAction
        text: i18nd("plasma_applet_org.kde.windowsmodern.languageselector", "Configure input methods…")
        icon.name: "configure"
        visible: root.kcmAuthorized
        onTriggered: KCMUtils.KCMLauncher.openSystemSettings("kcm_fcitx5")
    }

    Component.onCompleted: {
        Plasmoid.setInternalAction("configure", configureAction);
    }

    Plasma5Support.DataSource {
        id: remoteSource
        engine: "executable"
        connectedSources: []
        property bool pending: false

        onNewData: (sourceName, data) => {
            remoteTimeoutTimer.stop();
            if (!root.expanded && !pollSuppressTimer.running) {
                if (data["exit code"] === 0) {
                    const name = String(data["stdout"] || "").trim().split(/\r?\n/)[0];
                    if (root.desiredInputMethodName !== "") {
                        if (name === root.desiredInputMethodName) {
                            root.inputMethodName = name;
                            if (!desiredConfirmTimer.running) {
                                desiredConfirmTimer.start();
                            }
                        } else {
                            desiredConfirmTimer.stop();
                            root.applyInputMethodSwitch(root.desiredInputMethodName);
                        }
                    } else {
                        root.inputMethodName = name;
                    }
                    if (root.methodsLoaded && name !== "" && !root.availableInputMethods.includes(name)) {
                        root.methodsLoaded = false;
                        root.refreshAvailableInputMethods();
                    }
                } else if (root.desiredInputMethodName === "") {
                    root.inputMethodName = "";
                }
            }
            remoteSource.pending = false;
            remoteSource.disconnectSource(sourceName);
        }
    }

    Plasma5Support.DataSource {
        id: groupSource
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            const groupName = data["exit code"] === 0
                    ? String(data["stdout"] || "").trim().split(/\r?\n/)[0]
                    : "";
            groupSource.disconnectSource(sourceName);
            if (groupName !== "") {
                root.activeMethodsCommand = root.groupInfoCommand(groupName);
                methodsTimeoutTimer.restart();
                methodsSource.connectSource(root.activeMethodsCommand);
            } else {
                methodsTimeoutTimer.stop();
                root.methodsPending = false;
            }
        }
    }

    Plasma5Support.DataSource {
        id: methodsSource
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            methodsTimeoutTimer.stop();
            root.activeMethodsCommand = "";
            let loaded = false;
            if (data["exit code"] === 0) {
                const methods = root.parseInputMethods(String(data["stdout"] || ""));
                if (methods.length > 0) {
                    root.inputMethodItems = methods;
                    root.availableInputMethods = methods.map(method => method.name);
                    root.methodsLoaded = true;
                    loaded = true;
                    if (methods.length === 1 && !root.reloadAttempted) {
                        root.reloadAttempted = true;
                        reloadSource.connectSource("fcitx5-remote -r");
                    }
                }
            }
            if (!loaded) {
                root.pendingCycleSteps = 0;
            }
            root.methodsPending = false;
            methodsSource.disconnectSource(sourceName);
            if (root.methodsLoaded && root.pendingCycleSteps !== 0) {
                const steps = root.pendingCycleSteps;
                root.pendingCycleSteps = 0;
                root.applyInputMethodCycle(steps);
            }
        }
    }

    Plasma5Support.DataSource {
        id: reloadSource
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            reloadSource.disconnectSource(sourceName);
            reloadRefreshTimer.restart();
        }
    }

    Plasma5Support.DataSource {
        id: switchSource
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            if (data["exit code"] !== 0) {
                console.warn("Fcitx 5 input method switch failed:", data["stderr"]);
            }
            switchSource.disconnectSource(sourceName);
        }
    }

    Plasma5Support.DataSource {
        id: hotkeySource
        engine: "executable"
        connectedSources: []
        property bool pending: false

        onNewData: (sourceName, data) => {
            hotkeyTimeoutTimer.stop();
            if (data["exit code"] === 0) {
                const configOutput = String(data["stdout"] || "");
                const triggerKey = root.firstKeyFromConfig(configOutput, "TriggerKeys");
                const groupKey = root.firstKeyFromConfig(configOutput, "EnumerateGroupForwardKeys");
                const rawShortcut = triggerKey || groupKey;
                if (rawShortcut !== "") {
                    root.changeShortcut = root.formatShortcut(rawShortcut);
                    root.shortcutLoaded = true;
                }
            }
            hotkeySource.pending = false;
            hotkeySource.disconnectSource(sourceName);
        }
    }

    Timer {
        interval: 300
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.pollInputMethod()
    }

    Timer {
        id: shortcutRetryTimer
        interval: 5000
        running: !root.shortcutLoaded
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshShortcut()
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshAvailableInputMethods()
    }

    Timer {
        id: reloadRefreshTimer
        interval: 1000
        repeat: false
        onTriggered: root.refreshAvailableInputMethods()
    }

    Timer {
        id: pendingSwitchTimer
        interval: 250
        repeat: false
        onTriggered: {
            const name = root.pendingInputMethodName;
            if (name === "") {
                return;
            }
            if (root.expanded) {
                pendingSwitchTimer.restart();
                return;
            }
            root.pendingInputMethodName = "";
            root.switchInputMethod(name);
        }
    }

    Timer {
        id: desiredSwitchTimer
        interval: 2200
        repeat: false
        onTriggered: {
            root.desiredInputMethodName = "";
            desiredConfirmTimer.stop();
        }
    }

    Timer {
        id: desiredConfirmTimer
        interval: 800
        repeat: false
        onTriggered: root.desiredInputMethodName = ""
    }

    Timer {
        id: pollSuppressTimer
        interval: 300
        repeat: false
    }

    Timer {
        id: remoteTimeoutTimer
        interval: 3000
        repeat: false
        onTriggered: {
            if (remoteSource.pending) {
                remoteSource.pending = false;
                remoteSource.disconnectSource(root.remoteCommand);
            }
        }
    }

    Timer {
        id: hotkeyTimeoutTimer
        interval: 4000
        repeat: false
        onTriggered: {
            if (hotkeySource.pending) {
                hotkeySource.pending = false;
                hotkeySource.disconnectSource(root.hotkeyCommand);
            }
        }
    }

    Timer {
        id: methodsTimeoutTimer
        interval: 6000
        repeat: false
        onTriggered: {
            if (root.methodsPending) {
                groupSource.disconnectSource("fcitx5-remote -q");
                if (root.activeMethodsCommand !== "") {
                    methodsSource.disconnectSource(root.activeMethodsCommand);
                    root.activeMethodsCommand = "";
                }
                root.methodsPending = false;
                root.pendingCycleSteps = 0;
            }
        }
    }

    function pollInputMethod(): void {
        if (remoteSource.pending || root.expanded || pollSuppressTimer.running) {
            return;
        }
        remoteSource.pending = true;
        remoteTimeoutTimer.restart();
        remoteSource.connectSource(root.remoteCommand);
    }

    function refreshShortcut(): void {
        if (hotkeySource.pending) {
            return;
        }
        hotkeySource.pending = true;
        hotkeyTimeoutTimer.restart();
        hotkeySource.connectSource(root.hotkeyCommand);
    }

    function refreshAvailableInputMethods(): void {
        if (root.methodsPending) {
            return;
        }
        root.methodsPending = true;
        methodsTimeoutTimer.restart();
        groupSource.connectSource("fcitx5-remote -q");
    }

    function groupInfoCommand(groupName: string): string {
        return "gdbus call --session --dest org.fcitx.Fcitx5 --object-path /controller --method org.fcitx.Fcitx.Controller1.FullInputMethodGroupInfo " + root.shellArgument(groupName);
    }

    function shellArgument(value: string): string {
        return "\"" + String(value).replace(/\\/g, "\\\\").replace(/"/g, "\\\"").replace(/\$/g, "\\$").replace(/`/g, "\\`") + "\"";
    }

    function unescapeVariantString(value: string): string {
        return String(value).replace(/\\(['\\nrt])/g, (match, char) => {
            switch (char) {
            case "n":
                return "\n";
            case "r":
                return "\r";
            case "t":
                return "\t";
            default:
                return char;
            }
        });
    }

    function parseInputMethods(output: string): var {
        const methods = [];
        const tuplePattern = /\('((?:[^'\\]|\\.)*)',\s*'((?:[^'\\]|\\.)*)',\s*'((?:[^'\\]|\\.)*)',\s*'((?:[^'\\]|\\.)*)',\s*'((?:[^'\\]|\\.)*)',\s*'((?:[^'\\]|\\.)*)',\s*'((?:[^'\\]|\\.)*)',\s*(true|false)\s*,/g;
        let match;
        while ((match = tuplePattern.exec(output)) !== null) {
            if (match[8] !== "true") {
                continue;
            }
            methods.push({
                name: root.unescapeVariantString(match[1]),
                displayName: root.unescapeVariantString(match[2]),
                nativeName: root.unescapeVariantString(match[3]),
                icon: root.unescapeVariantString(match[4]),
                label: root.unescapeVariantString(match[5])
            });
        }
        return methods;
    }

    function cycleInputMethod(steps: int): void {
        if (steps === 0) {
            return;
        }
        root.pendingCycleSteps += steps;
        root.refreshAvailableInputMethods();
    }

    function applyInputMethodCycle(steps: int): void {
        const methods = root.availableInputMethods;
        if (methods.length < 2 || steps === 0) {
            return;
        }

        let index = methods.indexOf(root.inputMethodName);
        if (index < 0) {
            index = 0;
        }
        const count = methods.length;
        const nextIndex = ((index + steps) % count + count) % count;
        const nextMethod = String(methods[nextIndex]);
        if (nextMethod === "" || nextMethod === root.inputMethodName) {
            return;
        }

        root.switchInputMethod(nextMethod);
    }

    function suppressPolling(duration: int): void {
        pollSuppressTimer.interval = duration;
        pollSuppressTimer.restart();
    }

    function applyInputMethodSwitch(name: string): void {
        if (name === "") {
            return;
        }
        root.inputMethodName = name;
        root.suppressPolling(150);
        switchSource.connectSource("fcitx5-remote -s " + root.shellArgument(name));
    }

    function switchInputMethod(name: string): void {
        if (name === "") {
            return;
        }
        // Keep retrying if Fcitx still reports the old method, which happens
        // when per-window state applies the command to the wrong context.
        root.desiredInputMethodName = name;
        desiredSwitchTimer.restart();
        desiredConfirmTimer.stop();
        root.applyInputMethodSwitch(name);
    }

    function selectInputMethod(name: string): void {
        root.expanded = false;
        if (name === "") {
            return;
        }
        root.desiredInputMethodName = "";
        desiredSwitchTimer.stop();
        desiredConfirmTimer.stop();
        // Fcitx 5 reports the popup's own input state while it has focus, and
        // with per-window input state the switch only applies after it closes.
        root.pendingInputMethodName = name;
        pendingSwitchTimer.restart();
    }

    function nativeNameForInputMethod(method: var): string {
        if (method.nativeName && method.nativeName !== method.displayName) {
            return String(method.nativeName);
        }
        switch (method.name) {
        case "keyboard-custom":
            return "English, Español";
        case "keyboard-shavian":
            return "𐑖𐑱𐑝𐑾𐑯";
        default:
            return "";
        }
    }

    function labelForInputMethod(inputMethod: string): string {
        const name = String(inputMethod || "").toLowerCase();
        if (name === "") {
            return "LAT";
        }

        if (name.includes("shn") || name.includes("shan") || name.includes("shavian")) {
            return "SHA";
        }

        if (name.startsWith("keyboard-") || name === "keyboard") {
            return "LAT";
        }

        if (name.includes("pinyin")
                || name.includes("wubi")
                || name.includes("shuangpin")
                || name.includes("cangjie")
                || name.includes("erbi")
                || name.includes("ziranma")
                || name.includes("wanfeng")
                || ["wbx", "wbpy", "qxm", "zrm", "db", "table", "chewing"].includes(name)) {
            return "CHI";
        }

        const letters = name.replace(/^keyboard-/, "").replace(/[^a-z]/g, "");
        if (letters.length === 0) {
            return "LAT";
        }
        return letters.slice(0, 3).padEnd(3, "X").toUpperCase();
    }

    function firstKeyFromConfig(configOutput: string, keyName: string): string {
        const block = configOutput.match(new RegExp("'" + keyName + "':\\s*<\\{([^}]*)\\}>"));
        if (!block) {
            return "";
        }
        const key = block[1].match(/<'([^']*)'>/);
        return key ? key[1] : "";
    }

    function formatShortcut(shortcut: string): string {
        return String(shortcut).split("+").map(part => {
            const key = part.trim();
            switch (key.toLowerCase()) {
            case "control":
            case "ctrl":
                return "Ctrl";
            case "space":
                return "Space";
            case "super":
            case "meta":
                return "Super";
            case "alt":
                return "Alt";
            case "shift":
                return "Shift";
            default:
                return key.length <= 1 ? key.toUpperCase() : key.charAt(0).toUpperCase() + key.slice(1);
            }
        }).join("+");
    }
}
