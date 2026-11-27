import QtQuick
import "../styles"

Item {
    id: root
    required property string title
    property string detail: ""
    property string backLabel: ""
    property string closeLabel: ""
    property alias showNotificationBadge: badge.showWhenUnread
    signal backRequested()
    signal closeRequested()

    implicitHeight: 28
    NavigationButton {
        id: back
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: root.backLabel !== ""
        back: true
        Accessible.name: root.backLabel
        onClicked: root.backRequested()
    }
    Text {
        id: heading
        anchors.verticalCenter: parent.verticalCenter
        x: back.visible ? back.width + 6 : 0
        width: Math.max(0, (badge.visible ? badge.x : trailing.x) - x - 6)
        text: root.title
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Theme.textPrimary
        font.pixelSize: 18
        font.weight: Font.DemiBold
    }
    NotificationBadge {
        id: badge
        anchors.verticalCenter: parent.verticalCenter
        // Center the badge when the title fits, then use the space beside it.
        x: Math.min(Math.max((root.width - width) / 2, heading.x + heading.implicitWidth + 6),
                    trailing.x - width - 6)
    }
    Row {
        id: trailing
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Text {
            visible: root.detail !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width * 0.25)
            text: root.detail
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.textSecondary
            font.pixelSize: 12
        }
        NavigationButton {
            visible: root.closeLabel !== ""
            Accessible.name: root.closeLabel
            onClicked: root.closeRequested()
        }
    }
}
