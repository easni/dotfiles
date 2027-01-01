import QtQuick

import "../views"
import "../core"
import "../components"
import "../services"

FocusScope {
    property var islandContext: IslandRegistry.contextFor(parent)

    id: root
    focus: islandContext.state.mode !== islandContext.state.defaultMode
    Keys.forwardTo: [escapeKey]
    EscapeKeyHandler {
        id: escapeKey
        onTriggered: root.islandContext.navigation.reset()
    }

    property real availableWidth: 420
    property real availableHeight: 480

    readonly property Item currentView: viewLoader.item ?? defaultView
    implicitWidth: currentView.implicitWidth
    // The media view has no title row. Reserve space above its controls.
    readonly property real badgeRowHeight: topBadge.visible ? topBadge.height + 8 : 0
    implicitHeight: currentView.implicitHeight + badgeRowHeight

    NotificationBadge {
        id: topBadge
        visible: NotificationService.unreadCount > 0 && islandContext.state.mode === islandContext.state.mediaControlsMode
        anchors.top: parent.top
        anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
    }

    // Keep the thumbnail and sampled gradient ready while a toast covers them.
    DefaultView {
        id: defaultView
        visible: viewLoader.sourceComponent === null
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
    }

    Loader {
        id: viewLoader
        focus: true

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom

        width: item ? item.implicitWidth : 0
        height: item ? item.implicitHeight : 0

        sourceComponent: {
            if (islandContext.notifications.visible) return notificationView


            if (
                islandContext.state.mode === islandContext.state.defaultMode &&
                StatusManager.visible
            )
                return overlayView

            switch (islandContext.state.mode) {
            case islandContext.state.airDropSendMode:
                return sendView
            case islandContext.state.airDropMode:
                return airDropView
            case islandContext.state.brightnessMode:
                return brightnessView
            case islandContext.state.audioMode:
                return audioView
            case islandContext.state.bluetoothMode:
                return bluetoothView
            case islandContext.state.calendarMode:
                return calendarView
            case islandContext.state.appLauncherMode:
                return appLauncherView
            case islandContext.state.clipboardMode:
                return clipboardView


            case islandContext.state.expandedMode:
                return expandedView

            case islandContext.state.powerMenuMode:
                return powerMenuView

            case islandContext.state.controlCenterMode:
                return controlCenterView

            case islandContext.state.themeSelectorMode:
                return themeSelectorView

            case islandContext.state.wallpaperSelectorMode:
                return wallpaperSelectorView

            case islandContext.state.mediaControlsMode:
                return mediaView

            default:
                return null
            }
        }
    }

    Component {
        id: sendView
        AirDropSendView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }

    Component {
        id: airDropView
        AirDropView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }

    Component {
        id: brightnessView
        BrightnessView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }

    Component {
        id: audioView
        AudioView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }

    Component {
        id: bluetoothView
        BluetoothView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }

    Component {
        id: calendarView
        CalendarView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }

    Component {
        id: appLauncherView
        AppLauncherView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }
    Component {
        id: clipboardView
        ClipboardView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }

    Component {
        id: notificationView
        NotificationPopup { availableWidth: root.availableWidth }
    }

    Component {
        id: overlayView
        OverlayView { }
    }

    Component {
        id: expandedView
        ExpandedView { }
    }

    Component {
        id: powerMenuView
        PowerMenuView { }
    }

    Component {
        id: controlCenterView
        ControlCenterView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }

    Component {
        id: themeSelectorView
        ThemeSelectorView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }

    Component {
        id: wallpaperSelectorView
        WallpaperSelectorView { availableWidth: root.availableWidth; availableHeight: root.availableHeight }
    }

    Component {
        id: mediaView
        MediaView { }
    }
}
