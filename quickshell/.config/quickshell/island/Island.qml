import QtQuick

import "../styles"
import "../core"
import "../components"
import "../services"

Rectangle {
    property var islandContext: IslandRegistry.contextFor(parent)

    id: root

    property real availableWidth: 420
    property real availableHeight: 480
    property bool contentVisible: true
    property bool edgeDrag: false
    readonly property bool showingDropZone: fileDrop.containsDrag || edgeDrag || handoff.running
    onEdgeDragChanged: if (!edgeDrag && !fileDrop.containsDrag && !islandContext.state.modal) handoff.restart()
    Timer { id: handoff; interval: 180 }
    property bool edgeHovered: false
    readonly property bool pointerOverIsland: islandHover.hovered || edgeHovered
    onPointerOverIslandChanged: islandInteraction.handleHoverChanged(pointerOverIsland)

    clip: true

    radius: Theme.capsuleRadius
    color: Theme.background

    width: implicitWidth
    height: implicitHeight

    readonly property bool showingAirDrop: (IslandRegistry.target ?? IslandRegistry.defaultContext) === islandContext
        && (!!AirDropService.request || (AirDropService.showingResult && !showingDropZone
            && islandContext.state.mode === islandContext.state.defaultMode && !islandContext.notifications.visible))
    implicitWidth: showingAirDrop ? Math.min(420, availableWidth)
        : showingDropZone ? Math.min(520, availableWidth) : viewHost.implicitWidth
    readonly property real targetHeight: showingAirDrop ? banner.implicitHeight + 28
        : showingDropZone ? 102 : viewHost.implicitHeight
    implicitHeight: targetHeight

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Theme.animationNormal
            easing.type: Theme.animationHorizontal
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Theme.animationNormal
            easing.type: Theme.animationVertical
        }
    }

    HoverHandler {
        id: islandHover

        onHoveredChanged: {
            islandContext.notifications.hovered = hovered && islandContext.notifications.visible
        }
    }

    IslandInteraction {
        id: islandInteraction
        enabled: !root.showingAirDrop

        anchors.fill: parent
    }

    ViewHost {
        id: viewHost
        visible: root.contentVisible && !root.showingDropZone && !root.showingAirDrop
        availableWidth: root.availableWidth
        availableHeight: root.availableHeight

        anchors.centerIn: parent
    }

    FileDropZone {
        id: fileDrop
        anchors.fill: parent
        enabled: !root.islandContext.state.modal && !AirDropService.request
        showTarget: root.showingDropZone
        onFilesDropped: paths => {
            handoff.stop()
            root.islandContext.state.airDropFiles = paths
            root.islandContext.state.mode = root.islandContext.state.airDropSendMode
        }
    }

    AirDropBanner {
        id: banner
        visible: root.showingAirDrop
        width: Math.max(1, root.width - 36)
        anchors.centerIn: parent
    }
}
