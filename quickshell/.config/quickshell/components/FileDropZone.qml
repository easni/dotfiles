import QtQuick
import "../styles"

DropArea {
    id: root
    objectName: "islandFileDrop"
    keys: ["text/uri-list"]
    property bool showTarget: false
    signal filesDropped(var paths)

    function overAirDrop(x, y) {
        return tile.contains(tile.mapFromItem(root, x, y))
    }

    function acceptCopy(event) {
        if (event.supportedActions & Qt.CopyAction) event.accept(Qt.CopyAction)
        else event.accepted = false
    }
    onEntered: event => acceptCopy(event)
    onPositionChanged: event => acceptCopy(event)
    onDropped: event => {
        event.accepted = false
        if (!overAirDrop(event.x, event.y) || !(event.supportedActions & Qt.CopyAction)) return
        // Use the encoded MIME data so literal percent signs and URL escapes round-trip.
        const paths = []
        const lines = event.getDataAsString("text/uri-list").split(/\r?\n/)
        for (const line of lines) {
            if (!line || line.startsWith("#")) continue
            const match = /^file:\/\/(?:localhost)?(\/[^?#]*)$/i.exec(line)
            if (!match) return
            try {
                const path = decodeURIComponent(match[1])
                if (path.includes("\u0000")) return
                paths.push(path)
            } catch (e) { return }
        }
        if (!paths.length) return
        event.accept(Qt.CopyAction)
        filesDropped(paths)
    }

    Rectangle {
        id: tile
        visible: root.showTarget
        anchors.centerIn: parent
        width: Math.max(1, Math.min(204, parent.width - 20))
        height: Math.max(1, Math.min(76, parent.height - 12))
        radius: 16
        readonly property bool highlighted: root.containsDrag && root.overAirDrop(root.drag.x, root.drag.y)
        color: highlighted ? Qt.tint(Theme.surface, Qt.alpha(Theme.accent, 0.14)) : Theme.surface
        border.color: highlighted ? Theme.accent : Theme.border
        Column {
            id: destination
            anchors.centerIn: parent
            spacing: 4
            SvgIcon { source: "../assets/icons/airdrop.svg"; size: 26; anchors.horizontalCenter: parent.horizontalCenter }
            Text { text: "AirDrop"; color: Theme.textPrimary; font.pixelSize: 13; font.weight: Font.DemiBold }
        }
        NotificationBadge {
            anchors.left: destination.right
            anchors.leftMargin: 6
            anchors.top: destination.top
        }
    }
}
