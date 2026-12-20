pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../styles"
import "../services"
import "../components"

Item {
    id: root
    readonly property bool atStart: list.atYBeginning

    function scrollBy(pixels) {
        list.cancelFlick()
        list.contentY = list.originY + Math.max(0, Math.min(list.contentY - list.originY + pixels,
                                                            list.contentHeight - list.height))
    }

    function jumpNotification(direction) {
        list.cancelFlick()
        if (!list.count || (direction > 0 ? list.atYEnd : list.atYBeginning)) return
        // The viewport can start inside a variable-height card or in the gap after it.
        const top = list.contentY
        let index = list.indexAt(1, top)
        if (index < 0) index = list.indexAt(1, top + list.spacing)
        const card = list.itemAtIndex(index)
        if (!card) return
        if (direction > 0 && card.y <= top + 0.5) ++index
        if (direction < 0 && card.y >= top - 0.5) --index
        list.positionViewAtIndex(Math.max(0, Math.min(index, list.count - 1)), ListView.Beginning)
    }
    // Keep unread messages identifiable throughout this visit to the center.
    Component.onDestruction: NotificationService.markRead()

    ColumnLayout {
        anchors.fill: parent
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Notifications"
                color: Theme.textPrimary
                font.pixelSize: 16
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            NotificationButton {
                text: "Clear all"
                enabled: NotificationService.history.length > 0
                onClicked: NotificationService.clear()
            }
        }
        ListView {
            id: list
            objectName: "notificationHistory"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: NotificationService.history
            ScrollBar.vertical: ScrollBar { }
            delegate: NotificationCard {
                required property var modelData
                required property int index
                entry: modelData
                width: list.width
                height: implicitHeight
                onReadRequested: NotificationService.markEntryRead(entry.savedId)
                onDismissRequested: NotificationService.remove(index)
                onActionRequested: identifier => NotificationService.invoke(entry.savedId, identifier)
            }
            Text {
                anchors.centerIn: parent
                visible: NotificationService.history.length === 0
                text: "All caught up"
                color: Theme.textMuted
                font.pixelSize: 13
            }
        }
    }
}
