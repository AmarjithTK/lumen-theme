/*
    Lumen splash screen — matches the Plymouth boot capsule, then hands off
    quietly to the Plasma desktop. Deliberately no wordmark or icon.
*/
import QtQuick

Rectangle {
    id: root
    color: "#0b2a26"
    property int stage

    Image {
        id: backdrop
        anchors.fill: parent
        source: "images/backdrop.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Column {
        anchors.centerIn: parent
        spacing: 16

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 230
            height: 66
            radius: 33
            color: Qt.rgba(0.988, 0.976, 0.957, 0.96)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.92)

            Row {
                anchors.centerIn: parent
                spacing: 14

                Repeater {
                    model: 3
                    Rectangle {
                        width: 13
                        height: 13
                        radius: 6.5
                        color: "#e75b3a"
                        opacity: 0.35

                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: true
                            PauseAnimation { duration: index * 160 }
                            NumberAnimation { to: 1; duration: 420; easing.type: Easing.InOutQuad }
                            NumberAnimation { to: 0.35; duration: 420; easing.type: Easing.InOutQuad }
                        }
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Signing you in"
            color: "#17251f"
            font.family: "Bricolage Grotesque"
            font.pixelSize: 24
            font.weight: 600
        }
    }
}
