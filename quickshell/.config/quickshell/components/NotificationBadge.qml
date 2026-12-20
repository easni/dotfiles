import QtQuick
import "../services"
import "../core"

NotificationButton {
    property var islandContext: IslandRegistry.contextFor(parent)

    property bool showWhenUnread: true

    objectName: "notificationBadge"
    visible: showWhenUnread && NotificationService.unreadCount > 0
    text: "󰂚 " + (NotificationService.unreadCount > 99 ? "99+" : NotificationService.unreadCount)
    Accessible.name: NotificationService.unreadCount + " unread notifications"
    onClicked: islandContext.navigation.openNotifications()
}
