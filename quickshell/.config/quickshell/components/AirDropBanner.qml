import QtQuick
import QtQuick.Layouts
import "../services"
import "../styles"

ColumnLayout {
    id: root
    readonly property var offer: AirDropService.request
    spacing: 8
    Text {
        Layout.fillWidth: true
        text: root.offer ? "AirDrop from " + root.offer.sender : AirDropService.result
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
        color: Theme.textPrimary
        font.pixelSize: 14
        font.weight: Font.DemiBold
        elide: Text.ElideRight
        maximumLineCount: 1
    }
    Text {
        Layout.fillWidth: true
        visible: !!root.offer
        text: root.offer ? (root.offer.items.length > 1 ? root.offer.items.length + " items · " : "")
                           + root.offer.items.join(", ") : ""
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        color: Theme.textSecondary
        font.pixelSize: 13
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }
    RowLayout {
        visible: !!root.offer
        Layout.fillWidth: true
        NotificationButton {
            Layout.fillWidth: true
            objectName: "airDropDecline"
            focusPolicy: Qt.NoFocus
            text: "Decline"
            onClicked: AirDropService.answer(false)
        }
        NotificationButton {
            Layout.fillWidth: true
            objectName: "airDropAccept"
            focusPolicy: Qt.NoFocus
            text: "Accept"
            onClicked: AirDropService.answer(true)
        }
    }
}
