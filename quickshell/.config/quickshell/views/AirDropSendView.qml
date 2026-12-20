import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../core"
import "../services"
import "../styles"

FocusScope {
    id: root
    property var islandContext: IslandRegistry.contextFor(parent)
    required property real availableWidth
    required property real availableHeight
    implicitWidth: Math.min(520, availableWidth)
    implicitHeight: Math.min(284, availableHeight)
    readonly property var files: islandContext.state.airDropFiles
    property bool submitted: false
    property bool sent: false
    property string feedback: ""
    Component.onCompleted: forceActiveFocus()
    Keys.forwardTo: [escapeKey]
    EscapeKeyHandler { id: escapeKey; onTriggered: root.islandContext.navigation.reset() }

    AirDropDiscovery { id: discovery; active: !AirDropService.sending && !root.sent }
    Connections {
        target: AirDropService
        function onTransferFinished(ok, message) {
            if (!root.submitted) return
            root.submitted = false
            root.sent = ok
            root.feedback = message
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 6
        Item {
            Layout.fillWidth: true
            implicitHeight: 36
            Rectangle {
                id: airDropIcon
                anchors.centerIn: parent
                width: 36; height: 36; radius: 18
                color: Theme.surface
                SvgIcon { anchors.centerIn: parent; size: 23; source: "../assets/icons/airdrop.svg"; color: Theme.accent }
            }
            NotificationBadge {
                anchors.left: airDropIcon.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
            }
            NavigationButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                Accessible.name: "Close AirDrop"
                onClicked: root.islandContext.navigation.reset()
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "AirDrop"; font.pixelSize: 21; font.weight: Font.DemiBold; color: Theme.textPrimary
        }
        Text {
            Layout.fillWidth: true
            text: root.files.length === 1 ? root.files[0].split("/").pop() : root.files.length + " files"
            textFormat: Text.PlainText; elide: Text.ElideMiddle; horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 13; color: Theme.textSecondary
        }
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            GridView {
                id: grid
                objectName: "airDropRecipients"
                anchors.centerIn: parent
                readonly property int columns: Math.max(1, Math.min(count, Math.floor(parent.width / 96)))
                width: Math.min(parent.width, columns * 104)
                height: Math.min(parent.height, contentHeight)
                cellWidth: width / columns; cellHeight: 94
                clip: true
                visible: !root.sent && !AirDropService.sending
                model: discovery.peers
                delegate: Button {
                    id: contact
                    required property var modelData
                    width: grid.cellWidth; height: grid.cellHeight
                    hoverEnabled: true
                    property string label: modelData.name || "Apple device"
                    Accessible.name: "Send to " + label + " (" + modelData.mac + ")"
                    background: Rectangle { radius: 14; color: contact.hovered || contact.visualFocus ? Theme.surface : "transparent" }
                    contentItem: Column {
                        spacing: 4
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 46; height: width; radius: width / 2
                            gradient: Gradient {
                                GradientStop { position: 0; color: "#6287bc" }
                                GradientStop { position: 1; color: "#405777" }
                            }
                            Text {
                                anchors.centerIn: parent
                                text: contact.modelData.name ? Array.from(contact.modelData.name.trim())[0] || "•" : "?"
                                textFormat: Text.PlainText; color: "white"; font.pixelSize: 24; font.weight: Font.Medium
                            }
                        }
                        Text {
                            width: parent.width; horizontalAlignment: Text.AlignHCenter
                            text: contact.label; textFormat: Text.PlainText; color: Theme.textPrimary
                            font.pixelSize: 12; maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width; horizontalAlignment: Text.AlignHCenter
                            visible: !contact.modelData.name || discovery.peers.filter(p => p.name === contact.label).length > 1
                            text: contact.modelData.mac; color: Theme.textSecondary; font.pixelSize: 9
                        }
                    }
                    onClicked: {
                        root.feedback = "Sending to " + contact.label + "…"
                        root.submitted = AirDropService.sendFiles(modelData, root.files)
                    }
                }
            }
            Text {
                anchors.centerIn: parent; width: parent.width
                visible: !grid.visible || grid.count === 0
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; textFormat: Text.PlainText
                font.pixelSize: 13; color: Theme.textSecondary
                text: root.sent || root.submitted ? root.feedback : AirDropService.sending ? "Another transfer is in progress."
                    : discovery.error || (discovery.ready ? "Looking for nearby devices…" : "Starting AirDrop…")
            }
        }
        Text {
            visible: root.feedback !== "" && !root.submitted && !root.sent
            Layout.fillWidth: true; maximumLineCount: 3; wrapMode: Text.Wrap; elide: Text.ElideRight
            text: root.feedback; textFormat: Text.PlainText; color: Theme.warning; font.pixelSize: 12
        }
        NotificationButton {
            Layout.alignment: Qt.AlignHCenter
            visible: discovery.error !== "" && !root.sent && !AirDropService.sending
            text: "Retry discovery"; onClicked: discovery.retry()
        }
    }
}
