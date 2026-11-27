import QtQuick
import QtQuick.Shapes
import "../styles"

NotificationButton {
    id: root
    property bool back: false
    text: back ? "‹" : "×"
    subtle: true
    implicitWidth: 28
    padding: 0

    contentItem: Item {
        Shape {
            anchors.centerIn: parent
            width: 12
            height: 12
            ShapePath {
                fillColor: "transparent"
                strokeColor: root.hovered ? Theme.textPrimary : Theme.icon
                strokeWidth: 1.4
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: root.back ? "M8.5 1.5 L4 6 L8.5 10.5" : "M1.75 1.75 L10.25 10.25 M10.25 1.75 L1.75 10.25" }
            }
        }
    }
}
