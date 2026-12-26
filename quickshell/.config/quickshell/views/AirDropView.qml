import QtQuick
import QtQuick.Layouts
import Quickshell
import "../components"
import "../services"
import "../styles"

DeviceSettingsPage {
    title: "AirDrop"
    backLabel: "Back to expanded island"
    Text {
        Layout.fillWidth: true
        text: AirDropService.busy ? "Updating AirDrop…" : AirDropService.status
        textFormat: Text.PlainText
        color: Theme.textPrimary
        font.pixelSize: 14
        wrapMode: Text.Wrap
    }
    RowLayout {
        Layout.fillWidth: true
        enabled: !AirDropService.busy
        opacity: enabled ? 1 : 0.6
        NotificationButton { text: "On for 10 min"; objectName: text; Layout.fillWidth: true; onClicked: AirDropService.setWindow("10m") }
        NotificationButton { text: "On once"; objectName: text; Layout.fillWidth: true; onClicked: AirDropService.setWindow("once") }
        NotificationButton { text: "Off"; objectName: text; Layout.fillWidth: true; onClicked: AirDropService.setWindow("off") }
    }
    Text {
        Layout.fillWidth: true
        text: AirDropService.sending ? AirDropService.progress : AirDropService.result
        visible: text !== "" && !AirDropService.error
        textFormat: Text.PlainText
        color: Theme.textSecondary
        font.pixelSize: 13
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
    }
    RowLayout {
        Layout.fillWidth: true
        visible: AirDropService.link !== ""
        Text {
            Layout.fillWidth: true
            text: AirDropService.link
            textFormat: Text.PlainText
            color: Theme.textSecondary
            font.pixelSize: 12
            elide: Text.ElideMiddle
        }
        NotificationButton {
            text: "Copy link"
            onClicked: Quickshell.clipboardText = AirDropService.link
        }
    }
    Text {
        Layout.fillWidth: true
        visible: text !== ""
        text: AirDropService.error
        textFormat: Text.PlainText
        color: Theme.warning
        font.pixelSize: 12
        wrapMode: Text.Wrap
    }
}
