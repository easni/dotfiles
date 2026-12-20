import QtQuick
import QtQuick.Controls

import "../styles"
import "../core"
import "../island"
import "../services"

Item {
    property var islandContext: IslandRegistry.contextFor(parent)


    property Item batteryService

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row

        anchors.right: parent.right
        anchors.rightMargin: Theme.sectionGap
        anchors.verticalCenter: parent.verticalCenter

        spacing: 10

        StatusChip {
            visible: StatusManager.visible

            icon: StatusManager.icon
            title: StatusManager.title
        }

        Button {
            id: airDropButton
            objectName: "airDropButton"
            Accessible.name: "AirDrop"
            anchors.verticalCenter: pill.verticalCenter
            width: pill.implicitHeight
            height: width
            padding: 7
            hoverEnabled: true
            ToolTip.visible: hovered
            ToolTip.delay: 600
            ToolTip.text: "AirDrop"
            contentItem: SvgIcon { source: "../assets/icons/airdrop.svg" }
            background: Rectangle {
                radius: 10
                color: airDropButton.down ? Theme.buttonPressed : airDropButton.hovered ? Theme.buttonHover : Theme.surface
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            onClicked: islandContext.navigation.openDevicePage(islandContext.state.airDropMode)
        }

        Rectangle {
            id: pill

            color: Theme.surface
            radius: 10

            implicitWidth: icons.implicitWidth + 18
            implicitHeight: icons.implicitHeight + 10

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {

                acceptedButtons: Qt.LeftButton
                gesturePolicy: TapHandler.ReleaseWithinBounds

                onTapped: function(event) {

                    event.accepted = true

                    if (
                        islandContext.state.mode === islandContext.state.controlCenterMode
                    )
                        return

                    islandContext.navigation.openControlCenterFromRightSection()
                }
            }

            Row {
                id: icons

                anchors.centerIn: parent

                spacing: 14

                Text {
                    text: WifiService.icon
                    color: Theme.icon

                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 16
                }

                Text {
                    text: batteryService
                          ? batteryService.icon
                          : "󰁺"

                    color: Theme.icon

                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 16
                }
            }
        }
    }
}
