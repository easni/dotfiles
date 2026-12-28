import QtQuick

import "../styles"
import "../services"

Item {
    id: root

    property int barCount: 5
    property var barColors: null
    property int barWidth: 3
    property int spacingSize: 2

    property int baseHeight: 3
    property int extraHeight: 10

    implicitWidth:
        (barCount * barWidth) +
        ((barCount - 1) * spacingSize)

    implicitHeight:
        baseHeight + extraHeight

    Row {
        id: barsRow

        anchors.fill: parent

        spacing: root.spacingSize

        Repeater {

            model: root.barCount

            Rectangle {
                id: bar
                required property int index

                width: root.barWidth

                radius: width / 2

                anchors.verticalCenter: parent.verticalCenter
                // Keep fractional heights symmetric around the shared center.
                anchors.alignWhenCentered: false
                antialiasing: true

                color: Theme.textPrimary
                readonly property var tones: root.barColors?.[index]
                gradient: root.barColors ? artworkGradient : null
                Gradient {
                    id: artworkGradient
                    GradientStop {
                        position: 0
                        color: bar.tones?.[0] ?? Theme.textPrimary
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }
                    GradientStop {
                        position: 0.5
                        color: bar.tones?.[1] ?? Theme.textPrimary
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }
                    GradientStop {
                        position: 1
                        color: bar.tones?.[2] ?? Theme.textPrimary
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }
                }

                property real level:
                    index < MiniCavaService.bars.length
                        ? MiniCavaService.bars[index] / 100
                        : 0

                height:
                    root.baseHeight +
                    (level * root.extraHeight)

                // Cava already smooths at 60 Hz; follow it directly so brief
                // peaks aren't damped by a second animation.
            }
        }
    }
}
