import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "../styles"
import "../components"
import "../core"
import "../views"
import "../services"

Item {
    property var islandContext: IslandRegistry.contextFor(parent)

    id: root

    readonly property var displayBrightness: islandContext.displayBrightness ?? null
    clip: true
    
    property real availableWidth: 520
    property real availableHeight: 530
    implicitWidth: Math.min(520, availableWidth)
    implicitHeight: Math.min(530, availableHeight)

    function scrollBy(pixels) {
        // On narrow screens, scroll the controls out of the way before the history.
        if ((pixels > 0 && !scroll.atYEnd) || (pixels < 0 && history.atStart)) {
            scroll.cancelFlick()
            scroll.contentY = Math.max(0, Math.min(scroll.contentY + pixels, scroll.contentHeight - scroll.height))
        } else {
            history.scrollBy(pixels)
        }
    }

    function jumpNotification(direction) {
        if (!NotificationService.history.length) return
        scroll.cancelFlick()
        scroll.contentY = Math.max(0, scroll.contentHeight - scroll.height)
        history.jumpNotification(direction)
    }

    Shortcut { sequence: "J"; onActivated: root.scrollBy(40) }
    Shortcut { sequence: "K"; onActivated: root.scrollBy(-40) }
    Shortcut { sequence: "Ctrl+N"; onActivated: root.jumpNotification(1) }
    Shortcut { sequence: "Ctrl+P"; onActivated: root.jumpNotification(-1) }

    PanelHeader {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 22
        title: "Control Center"
        closeLabel: "Close control center"
        showNotificationBadge: false
        onCloseRequested: root.islandContext.navigation.reset()
    }

    Flickable {
        id: scroll
        anchors.fill: parent
        anchors.margins: 22
        anchors.topMargin: 68
        clip: true
        contentWidth: width
        contentHeight: content.height
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: content
            width: scroll.width
            height: Math.max(scroll.height, controlGrid.implicitHeight + spacing + notifications.Layout.minimumHeight)
            spacing: 18

            GridLayout {
                id: controlGrid
                Layout.fillWidth: true

                columns: root.width < 330 ? 1 : root.width < 500 ? 2 : 3

                columnSpacing: 12
                rowSpacing: 12

                ControlCard {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0

                    iconSource: WifiService.svgIcon

                    title: "Wi-Fi"

                    subtitle: WifiService.subtitle

                    active: WifiService.displayEnabled
                    enabled: WifiService.available && !WifiService.busy

                    onClicked: WifiService.toggle()
                }

                ControlCard {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0

                    iconSource: BluetoothService.icon

                    title: "Bluetooth"

                    subtitle: BluetoothService.subtitle

                    active: BluetoothService.enabled

                    onClicked: islandContext.navigation.openBluetooth()
                }

                ControlCard {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0

                    iconSource: root.displayBrightness?.brightnessIcon ?? "../assets/icons/brightness-half.svg"
                    title: "Brightness"
                    subtitle: root.displayBrightness?.available ? root.displayBrightness.brightness + "%" : "Display"
                    onClicked: islandContext.navigation.openBrightness()
                }

                ControlCard {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0

                    iconSource: NightLightService.icon

                    title: "Night Light"

                    subtitle: NightLightService.subtitle

                    active: NightLightService.enabled

                    onClicked: NightLightService.toggle()
                }

                ControlCard {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0

                    iconSource: FocusService.icon

                    title: "Focus"

                    subtitle: FocusService.subtitle

                    active: FocusService.enabled

                    onClicked: FocusService.toggle()
                }

                ControlCard {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    iconSource: AudioService.volumeIcon

                    title: "Audio"

                    subtitle: "Output & input"

                    onClicked: {
                        islandContext.navigation.openAudio()
                    }
                }
            }

            Rectangle {
                id: notifications
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 140

                radius: 14

                color: Theme.surface

                clip: true

                NotificationView {
                    id: history
                    anchors.fill: parent
                    anchors.margins: 14
                }
            }
        }
    }
}
