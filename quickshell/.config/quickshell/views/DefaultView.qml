import QtQuick
import "../views"
import "../services"
import "../components"

Item {
    id: root

    property real mediaOpacity: MediaService.isPlaying ? 1 : 0.5
    Behavior on mediaOpacity {
        NumberAnimation { duration: 180; easing.type: Easing.InOutQuad }
    }

    readonly property real badgeExtraWidth: unreadBadge.visible
        ? unreadBadge.implicitWidth + timeGroup.spacing : 0

    // Add the badge to the normal capsule width instead of consuming its padding.
    implicitWidth: Math.max(MediaService.hasPlayer ? 184 : 160,
        clockGroup.implicitWidth - badgeExtraWidth + (MediaService.hasPlayer ? 18 : 28))
        + badgeExtraWidth
    implicitHeight: 33

    AlbumSampler {
        id: palette
        source: cover.artworkReady ? cover.currentArt : ""
        sourceSize: cover.artworkSize
        barCount: visualizer.barCount
    }

    Row {
        id: row
        objectName: "compactContent"
        spacing: 8
        anchors.centerIn: parent

        Row {
            id: clockGroup
            spacing: MediaService.hasPlayer ? 40 : 8
            anchors.verticalCenter: parent.verticalCenter

            AlbumArt {
                id: cover
                width: 22
                height: 22
                radius: 5
                visible: MediaService.hasPlayer
                opacity: root.mediaOpacity
                anchors.verticalCenter: parent.verticalCenter
            }

            Row {
                id: timeGroup
                spacing: 8
                anchors.verticalCenter: parent.verticalCenter

                ClockView { anchors.verticalCenter: parent.verticalCenter }

                NotificationBadge {
                    id: unreadBadge
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Cava {
                id: visualizer
                barColors: palette.barColors
                visible: MediaService.hasPlayer
                opacity: root.mediaOpacity
                anchors.verticalCenter: parent.verticalCenter
            }
        }

    }
}
