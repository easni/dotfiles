import QtQuick
import Quickshell.Widgets
import "../styles"
import "../services"

ClippingRectangle {
    id: root
    objectName: "albumArt"

    width: 40
    height: 40
    radius: 8
    color: Theme.surface

    // Scale around the center without changing the space reserved by the row.
    property real pauseProgress: MediaService.isPaused ? 1 : 0
    scale: 1 - 0.25 * pauseProgress
    opacity: 1 - 0.25 * pauseProgress
    Behavior on pauseProgress {
        NumberAnimation { duration: 180; easing.type: Easing.InOutQuad }
    }

    readonly property string currentArt: MediaService.artUrl
    readonly property bool artworkReady: artwork.status === Image.Ready
    readonly property alias artworkSize: artwork.sourceSize

    Image {
        id: artwork

        anchors.fill: parent
        source: root.currentArt
        asynchronous: true
        cache: true
        smooth: true
        fillMode: Image.PreserveAspectCrop

        opacity: root.artworkReady ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 180
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: !root.artworkReady
        text: "♪"
        font.pixelSize: 16
        color: Theme.textPrimary
    }
}
