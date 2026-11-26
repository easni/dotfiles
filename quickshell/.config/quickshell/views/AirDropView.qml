import QtQuick
import QtQuick.Layouts
import "../components"
import "../services"
import "../styles"

DeviceSettingsPage {
    title: "AirDrop"
    backLabel: "Back to expanded island"
    Component.onCompleted: AirDropService.refresh()
    Timer { interval: 5000; repeat: true; running: true; onTriggered: AirDropService.refresh() }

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
        visible: text !== ""
        text: AirDropService.error
        textFormat: Text.PlainText
        color: Theme.warning
        font.pixelSize: 12
        wrapMode: Text.Wrap
    }
}
