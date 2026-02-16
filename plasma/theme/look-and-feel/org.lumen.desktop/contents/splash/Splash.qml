/*
    Lumen splash screen — paper-cut sunrise, cream sheet and wordmark.
*/
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: root
    color: "#f6e9da"
    property int stage

    Image {
        id: backdrop
        anchors.fill: parent
        source: "images/backdrop.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.62, 620)
        height: 224
        radius: 34
        color: Qt.rgba(1, 0.988, 0.973, 0.93)
        border.width: 1
        border.color: Qt.rgba(0.89, 0.86, 0.81, 0.92)

        Column {
            anchors.centerIn: parent
            spacing: 10

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12

                Rectangle {
                    width: 44
                    height: 44
                    radius: 14
                    color: "#17251f"
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        width: 24
                        height: 24
                        radius: 12
                        color: "#ffb17d"
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12
                    }
                    Rectangle {
                        width: 27
                        height: 3
                        radius: 1.5
                        color: "#fcf9f4"
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 8
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "lumen."
                    color: "#17251f"
                    font.family: "Bricolage Grotesque"
                    font.pixelSize: 40
                    font.weight: 700
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Signing you in"
                color: "#5b6a63"
                font.family: "Onest"
                font.pixelSize: 15
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8

                Repeater {
                    model: 3
                    Rectangle {
                        width: 7
                        height: 7
                        radius: 3.5
                        color: "#e75b3a"
                        opacity: 0.35

                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: true
                            PauseAnimation { duration: index * 180 }
                            NumberAnimation { to: 1; duration: 420; easing.type: Easing.InOutQuad }
                            NumberAnimation { to: 0.35; duration: 420; easing.type: Easing.InOutQuad }
                        }
                    }
                }
            }
        }
    }
}
