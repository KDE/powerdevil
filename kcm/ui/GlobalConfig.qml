/*
 *  SPDX-FileCopyrightText: 2023 Jakob Petsovits <jpetso@petsovits.com>
 *
 *  SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
 */

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

Kirigami.ScrollablePage {
    id: root

    title: i18nc("@title", "Advanced Power Settings")

    readonly property var globalSettings: kcm.settings.global
    readonly property var externalSettings: kcm.externalServiceSettings

    readonly property string percentageTemplate: i18nc("Percentage value example, used for formatting battery levels in the power management settings", "10%")
    readonly property var percentageExtractor: new RegExp(
        percentageTemplate
            // Make all the non-number, non-whitespace optional.
            .replace(/[^\d\s]/g, function(matched) { return matched + "?"; })
            // Replace the concrete number from percentageTemplate with a number expression.
            // Replace the concrete number from percentageTemplate with a number expression:
            // 100 or zero to two digits
            .replace(/\s*\d+\s*/, "\\s*(100|\\d{0,2})\\s*")
    )

    RegularExpressionValidator {
        id: percentageValidator
        regularExpression: root.percentageExtractor
    }

    function formatPercent(value, locale) {
        return percentageTemplate.replace(/[0-9]+/, Number(value).toLocaleString(locale, 'f', 0));
    }
    function extractPercent(text, locale) {
        const match = text.match(root.percentageExtractor);
        return match[1] ?? Number.fromLocaleString(locale, match[1]);
    }

    readonly property int maxImplicitWidthOfSpinBoxes: Math.max(
        batteryLowSpin.implicitWidth,
        batteryCriticalSpin.implicitWidth,
        peripheralBatteryLowSpin.implicitWidth,
        chargeStopThresholdSpin.implicitWidth,
        chargeStartThresholdSpin.implicitWidth
    )

    Kirigami.Form {
        anchors.left: parent.left
        anchors.right: parent.right

        Kirigami.FormGroup {
            id: batteryLevels

            title: i18nc("@title:group", "Battery Levels")
            visible: kcm.isPowerSupplyBatteryPresent || kcm.isPeripheralBatteryPresent

            Kirigami.FormEntry {
                title: i18nc(
                    "@label:spinbox Low battery level percentage for the main power supply battery",
                    "&Low level:"
                )
                visible: kcm.isPowerSupplyBatteryPresent
                clickEnabled: batteryLowSpin.enabled
                contentItem: RowLayout {
                    Kirigami.FormData.buddyFor: batteryLowSpin
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.SpinBox {
                        id: batteryLowSpin
                        Accessible.name: i18nc("@accessible:name:spinbox", "Low battery level")
                        Accessible.description: batteryLowContextualHelp.toolTipText
                        Layout.preferredWidth: root.maxImplicitWidthOfSpinBoxes
                        from: 0
                        to: 100

                        KCM.SettingStateBinding {
                            configObject: root.globalSettings
                            settingName: "BatteryLowLevel"
                        }
                        value: root.globalSettings.batteryLowLevel
                        onValueModified: {
                            root.globalSettings.batteryLowLevel = value;
                            // In Qt 6.6, SpinBox breaks the value binding on keyboard input. Restore it again.
                            value = Qt.binding(() => root.globalSettings.batteryLowLevel);
                        }

                        editable: true
                        validator: percentageValidator
                        textFromValue: root.formatPercent
                        valueFromText: root.extractPercent
                    }

                    Kirigami.ContextualHelpButton {
                        id: batteryLowContextualHelp
                        toolTipText: i18nc("@info:whatsthis", "The battery charge will be considered low when it drops to this level. Settings for low battery will be used instead of regular battery settings.")
                    }
                }
            }

            Kirigami.FormEntry {
                title: i18nc(
                    "@label:spinbox Critical battery level percentage for the main power supply battery",
                    "Cr&itical level:"
                )
                visible: kcm.isPowerSupplyBatteryPresent
                clickEnabled: batteryCriticalSpin.enabled
                contentItem: RowLayout {
                    Kirigami.FormData.buddyFor: batteryCriticalSpin
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.SpinBox {
                        id: batteryCriticalSpin
                        Accessible.name: i18nc("@accessible:name:spinbox", "Critical battery level")
                        Accessible.description: batteryCriticalContextualHelp.toolTipText
                        Layout.preferredWidth: root.maxImplicitWidthOfSpinBoxes
                        from: 0
                        to: batteryLowSpin.value

                        KCM.SettingStateBinding {
                            configObject: root.globalSettings
                            settingName: "BatteryCriticalLevel"
                        }
                        value: root.globalSettings.batteryCriticalLevel
                        onValueModified: {
                            root.globalSettings.batteryCriticalLevel = value;
                            // In Qt 6.6, SpinBox breaks the value binding on keyboard input. Restore it again.
                            value = Qt.binding(() => root.globalSettings.batteryCriticalLevel);
                        }

                        editable: true
                        validator: percentageValidator
                        textFromValue: root.formatPercent
                        valueFromText: root.extractPercent
                    }

                    Kirigami.ContextualHelpButton {
                        id: batteryCriticalContextualHelp
                        toolTipText: i18nc("@info:whatsthis", "The battery charge will be considered critical when it drops to this level. After a brief warning, the system will automatically suspend or shut down, according to the configured critical battery level action.")
                    }
                }
            }

            Kirigami.FormEntry {
                visible: batteryCriticalCombo.visible && !batteryCriticalCombo.isConfiguredValueSupported
                fullWidth: true
                contentItem: Kirigami.InlineMessage {
                    visible: true
                    Layout.fillWidth: true
                    type: Kirigami.MessageType.Warning
                    text: i18nc("@info:status", "The action you had previously configured for reaching the critical battery level is now unsupported on your system. Please select a different one.")
                }
            }

            Kirigami.FormEntry {
                title: i18nc(
                    "@label:combobox Power action such as sleep/hibernate that will be executed when the critical battery level is reached",
                    "A&t critical level:"
                )
                visible: batteryCriticalSpin.visible
                clickEnabled: contentItem.enabled
                contentItem: ComboBoxWithIcon {
                    id: batteryCriticalCombo
                    Accessible.name: i18nc("@accessible:name:combobox", "Action performed at critical battery level")

                    model: kcm.batteryCriticalActionModel
                    textRole: "name"
                    valueRole: "value"

                    readonly property bool isConfiguredValueSupported: currentValue === root.globalSettings.batteryCriticalAction

                    KCM.SettingStateBinding {
                        configObject: root.globalSettings
                        settingName: "BatteryCriticalAction"
                    }
                    Component.onCompleted: {
                        // indexOfValue() is invalid before onCompleted, so wait until here to bind currentIndex.
                        currentIndex = Qt.binding(() => indexOfValue(root.globalSettings.batteryCriticalAction));
                    }
                    onActivated: {
                        root.globalSettings.batteryCriticalAction = currentValue;
                    }
                }
            }

            Kirigami.FormEntry {
                title: i18nc(
                    "@label:spinbox Low battery level percentage for peripheral devices",
                    "Low level for peripheral d&evices:"
                )
                visible: kcm.isPeripheralBatteryPresent
                clickEnabled: peripheralBatteryLowSpin.enabled
                contentItem: RowLayout {
                    Kirigami.FormData.buddyFor: peripheralBatteryLowSpin
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.SpinBox {
                        id: peripheralBatteryLowSpin
                        Accessible.name: i18nc("@accessible:name:spinbox", "Low battery level for peripheral devices")
                        Accessible.description: peripheralBatteryLowContextualHelp.toolTipText
                        Layout.preferredWidth: root.maxImplicitWidthOfSpinBoxes
                        from: 0
                        to: 100

                        KCM.SettingStateBinding {
                            configObject: root.globalSettings
                            settingName: "PeripheralBatteryLowLevel"
                        }
                        value: root.globalSettings.peripheralBatteryLowLevel
                        onValueModified: {
                            root.globalSettings.peripheralBatteryLowLevel = value;
                            // In Qt 6.6, SpinBox breaks the value binding on keyboard input. Restore it again.
                            value = Qt.binding(() => root.globalSettings.peripheralBatteryLowLevel);
                        }

                        editable: true
                        validator: percentageValidator
                        textFromValue: root.formatPercent
                        valueFromText: root.extractPercent
                    }

                    Kirigami.ContextualHelpButton {
                        id: peripheralBatteryLowContextualHelp
                        toolTipText: i18nc("@info:whatsthis", "The battery charge for peripheral devices will be considered low when it reaches this level.")
                    }
                }
            }
        }

        Kirigami.FormGroup {
            id: chargeLimit

            title: i18nc("@title:group", "Charge Limit")
            visible: kcm.isChargeStopThresholdSupported || kcm.isChargeStartThresholdSupported || kcm.isBatteryConservationModeSupported

            Kirigami.FormEntry {
                title: i18nc("@label:checkbox", "&Battery protection:")
                visible: kcm.isBatteryConservationModeSupported
                clickEnabled: contentItem.enabled
                contentItem: QQC2.CheckBox {
                    id: batteryConservationModeCheck
                    checked: root.externalSettings.batteryConservationMode
                    onToggled: root.externalSettings.batteryConservationMode = checked

                    text: i18nc("@text:checkbox", "Limit the maximum battery charge")
                    Accessible.name: text
                }
            }

            Kirigami.FormEntry {
                title: i18nc(
                    "@label:spinbox Battery will stop charging when this charge percentage is reached",
                    "&Stop charging at:"
                )
                visible: kcm.isChargeStopThresholdSupported
                clickEnabled: contentItem.enabled
                contentItem: QQC2.SpinBox {
                    id: chargeStopThresholdSpin
                    Layout.preferredWidth: root.maxImplicitWidthOfSpinBoxes
                    from: 50
                    to: 100

                    value: root.externalSettings.chargeStopThreshold
                    onValueModified: {
                        if (kcm.isChargeStopThresholdSupported) {
                            root.externalSettings.chargeStopThreshold = value;
                        }
                    }

                    onActiveFocusChanged: {
                        if (!activeFocus) {
                            // In Qt 6.6, SpinBox breaks the value binding on keyboard input. Restore it again.
                            value = Qt.binding(() => root.externalSettings.chargeStopThreshold);
                        }
                    }

                    editable: true
                    validator: percentageValidator
                    textFromValue: root.formatPercent
                    // HACK: work around qqc2-desktop-style's auto-update behavior, which awkwarkdly
                    // resets the while you're editing it and applies the range constraints. Instead
                    // manually recreate the upstream behavior: only update on Return and focus loss
                    valueFromText: (text, locale) => activeFocus
                        ? chargeStopThresholdSpin.value
                        : root.extractPercent(text, locale)

                    Keys.priority: Keys.BeforeItem
                    Keys.onUpPressed: event => {
                        value = Number(root.extractPercent(displayText, locale))
                        event.accepted = false // pass to SpinBox key handler
                    }
                    Keys.onDownPressed: event => {
                        value = Number(root.extractPercent(displayText, locale))
                        event.accepted = false // pass to SpinBox key handler
                    }
                    Keys.onReturnPressed: {
                        value = Number(root.extractPercent(displayText, locale))
                        valueModified();
                    }
                    Keys.onEnterPressed: event => Keys.returnPressed(event)
                }
            }

            Kirigami.FormEntry {
                title: i18nc(
                    "@label:spinbox Battery will start charging again when this charge percentage is reached, after having hit the stop-charging threshold earlier",
                    "Start charging once &below:"
                )
                visible: kcm.isChargeStartThresholdSupported
                clickEnabled: contentItem.enabled
                contentItem: QQC2.SpinBox {
                    id: chargeStartThresholdSpin
                    Layout.preferredWidth: root.maxImplicitWidthOfSpinBoxes
                    from: 1
                    to: chargeStopThresholdSpin.value // max value == "always charge right up to charge limit"

                    value: root.externalSettings.chargeStartThreshold > 0 ? root.externalSettings.chargeStartThreshold : to;

                    function setChargeStartThreshold() {
                        if (kcm.isChargeStartThresholdSupported) {
                            root.externalSettings.chargeStartThreshold = value < to ? value : 0;
                        }
                    }
                    property int lockstepUpperBound: -1 // tracks externalSettings and manual user changes, not range limit changes

                    onActiveFocusChanged: {
                        if (!activeFocus) {
                            // In Qt 6.6, SpinBox breaks the value binding on keyboard input.
                            // We do too, in onToChanged. Restore it again.
                            value = Qt.binding(() => root.externalSettings.chargeStartThreshold > 0 ? root.externalSettings.chargeStartThreshold : to);
                        }
                    }

                    onValueModified: {
                        setChargeStartThreshold();
                        lockstepUpperBound = value;
                    }
                    onToChanged: {
                        // Follow the stop threshold back up until the value we started from.
                        if (root.externalSettings.chargeStartThreshold > 0 && to == value) {
                            lockstepUpperBound = value;
                        }
                        else if (root.externalSettings.chargeStartThreshold == 0 && to <= lockstepUpperBound) {
                            value = to;
                        }
                        setChargeStartThreshold();
                    }
                    Connections {
                        target: root.externalSettings
                        function onChargeStartThresholdChanged() {
                            if (root.externalSettings.chargeStartThreshold == 0) {
                                chargeStartThresholdSpin.lockstepUpperBound = chargeStartThresholdSpin.to;
                            }
                        }
                    }
                    Component.onCompleted: {
                        chargeStartThresholdSpin.lockstepUpperBound = value;
                    }

                    editable: true
                    validator: percentageValidator
                    textFromValue: root.formatPercent
                    valueFromText: (text, locale) => activeFocus
                        ? value
                        : root.extractPercent(text, locale)
                    Keys.priority: Keys.BeforeItem
                    Keys.onReturnPressed: {
                        value = Number(root.extractPercent(displayText, locale))
                        valueModified();
                    }
                    Keys.onUpPressed: event => {
                        value = Number(root.extractPercent(displayText, locale))
                        event.accepted = false // pass to SpinBox key handler
                    }
                    Keys.onDownPressed: event => {
                        value = Number(root.extractPercent(displayText, locale))
                        event.accepted = false // pass to SpinBox key handler
                    }
                    Keys.onEnterPressed: event => Keys.returnPressed(event)
                }
            }

            Kirigami.FormEntry {
                visible: chargeLimit.visible && kcm.chargeStopThresholdMightNeedReconnect
                fullWidth: true
                contentItem: Kirigami.InlineMessage {
                    id: chargeStopThresholdReconnectMessage

                    Layout.fillWidth: true
                    visible: true
                    implicitWidth: batteryThresholdExplanation.implicitWidth
                    type: Kirigami.MessageType.Warning
                    text: i18nc("@info:status", "You might have to disconnect and re-connect the power source to start charging the battery again.")
                }
            }

            Kirigami.FormEntry {
                // High thresholds and disabled conservation mode can shorten battery lifespan.
                visible: (chargeLimit.visible && !chargeStopThresholdReconnectMessage.visible && chargeStopThresholdSpin.value > 85)
                    || (batteryConservationModeCheck.visible && !batteryConservationModeCheck.checked)
                fullWidth: true
                contentItem: Kirigami.InlineMessage {
                    id: batteryThresholdExplanation

                    Layout.fillWidth: true
                    visible: true
                    implicitWidth: Kirigami.Units.gridUnit * 16
                    text: i18nc("@info", "Regularly charging the battery close to 100%, or fully discharging it, may accelerate deterioration of battery health. By limiting the maximum battery charge, you can help extend the battery lifespan.")
                }
            }
        }

        Kirigami.FormGroup {
            title: batteryLevels.visible || chargeLimit.visible ? i18nc("@title:group Miscellaneous power management settings that didn't fit elsewhere", "Other Settings") : ""

            Kirigami.FormEntry {
                title: i18nc("@label:checkbox", "&Media playback:")
                clickEnabled: contentItem.enabled
                contentItem: QQC2.CheckBox {
                    text: i18nc("@text:checkbox", "Pause media players when suspending")
                    Accessible.name: text

                    KCM.SettingStateBinding {
                        configObject: root.globalSettings
                        settingName: "PausePlayersOnSuspend"
                    }
                    checked: root.globalSettings.pausePlayersOnSuspend
                    onToggled: { root.globalSettings.pausePlayersOnSuspend = checked; }
                }
            }

            Kirigami.FormEntry {
                title: i18nc("@label:button", "Related pages:")
                clickEnabled: false
                contentItem: ColumnLayout {
                    id: relatedPagesLayout
                    Kirigami.FormData.buddyFor: firstRelatedPage
                    spacing: 0

                    readonly property real maxPageButtonImplicitWidth: Math.max(
                        firstRelatedPage.implicitWidth,
                        keyboardShortcutsPage.implicitWidth,
                        screenLockingPage.implicitWidth,
                        desktopSessionsPage.implicitWidth,
                        activitiesPage.implicitWidth,
                    )

                    MostUsedItem {
                        id: firstRelatedPage
                        kcmIcon: "preferences-desktop-notification-bell"
                        kcmName: i18nc(
                            "@text:button Name of KCM, plus Power Management notification category",
                            "Notifications: Power Management"
                        )
                        Accessible.name: i18n("Open \"Notifications\" settings page, \"Power Management\" section")
                        Layout.preferredWidth: relatedPagesLayout.maxPageButtonImplicitWidth
                        onClicked: KCM.KCMLauncher.openSystemSettings("kcm_notifications", "--notifyrc=powerdevil")
                    }
                    MostUsedItem {
                        id: keyboardShortcutsPage
                        kcmIcon: "preferences-desktop-keyboard-shortcut"
                        kcmName: i18nc(
                            "@text:button Name of KCM, plus Power Management shortcut category",
                            "Shortcuts: Power Management"
                        )
                        Accessible.name: i18n("Open \"Shortcuts\" settings page, \"Power Management\" section")
                        Layout.preferredWidth: relatedPagesLayout.maxPageButtonImplicitWidth
                        onClicked: KCM.KCMLauncher.openSystemSettings("kcm_keys", "org_kde_powerdevil")
                    }
                    MostUsedItem {
                        id: screenLockingPage
                        kcmIcon: "preferences-desktop-user-password"
                        kcmName: i18nc("@text:button Name of KCM", "Screen Locking")
                        Accessible.name: i18n("Open \"Screen Locking\" settings page")
                        Layout.preferredWidth: relatedPagesLayout.maxPageButtonImplicitWidth
                        onClicked: KCM.KCMLauncher.openSystemSettings("kcm_screenlocker")
                    }
                    MostUsedItem {
                        id: desktopSessionsPage
                        kcmIcon: "system-log-out"
                        kcmName: i18nc("@text:button Name of KCM", "Desktop Session")
                        Accessible.name: i18n("Open \"Desktop Session\" settings page")
                        Layout.preferredWidth: relatedPagesLayout.maxPageButtonImplicitWidth
                        onClicked: KCM.KCMLauncher.openSystemSettings("kcm_smserver")
                    }
                    MostUsedItem {
                        id: activitiesPage
                        kcmIcon: "preferences-desktop-activities"
                        kcmName: i18nc("@text:button Name of KCM", "Activities")
                        Accessible.name: i18n("Open \"Activities\" settings page")
                        Layout.preferredWidth: relatedPagesLayout.maxPageButtonImplicitWidth
                        onClicked: KCM.KCMLauncher.openSystemSettings("kcm_activities")
                    }
                }
            }
        }
    }
}
