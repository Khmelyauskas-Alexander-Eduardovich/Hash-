import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import "GameLogic.js" as Logic

Page {
    id: highscoresPage
    readonly property color pColor: "#E95420"
    readonly property color bgColor: "#1C1B1F"
    readonly property color sColor: "#2B2930"


    // Инициализируем пустым объектом, чтобы не было TypeError
    property var user: ({ "name": "", "nick": "", "avatar": "" })

    function refresh() {
        user = Logic.getActiveProfile();
    }

    Component.onCompleted: refresh()
    onVisibleChanged: if (visible) refresh()

    background: Rectangle { color: bgColor }

    header: ToolBar {
        background: Rectangle {
            color: "#111111"
            anchors.fill: parent
        }

        height: 64
        RowLayout {
            anchors.fill: parent; anchors.margins: 16
            Button {
                text: "←"; onClicked: mainStack.pop()
                background: null
                contentItem: Text { text: "←"; color: "white"; font.pixelSize: 24 }
            }
            Label { text: qsTr("History"); color: "white"; font.pixelSize: 20; Layout.fillWidth: true }
        }
        z: 1000
        clip: true
    }

    ColumnLayout {
        anchors.fill: parent; spacing: 10

        // Профиль
        Rectangle {
            Layout.fillWidth: true; height: 100; color: "#111111"
            MouseArea { anchors.fill: parent; onClicked: mainStack.push("ProfilesList.qml") }
            RowLayout {
                anchors.fill: parent; anchors.margins: 20; spacing: 15
                Rectangle {
                    width: 60; height: 60; radius: 30; color: sColor; clip: true
                    Text { anchors.centerIn: parent; text: "👤"; font.pixelSize: 30; visible: !img.visible }
                    Image {
                        id: img
                        anchors.fill: parent
                        // Исправлено: убрали странную склейку "default.png" + user.avatar
                        source: (user.avatar && user.avatar !== "") ? user.avatar : "default.png"
                        fillMode: Image.PreserveAspectCrop
                        onStatusChanged: if (status === Image.Error) source = "default.png"
                    }
                }
                Column {
                    Label { text: user.name || "User"; color: "white"; font.bold: true }
                    Label { text: user.nick || "Player"; color: pColor; font.pixelSize: 14 }
                }
            }
            z: 100
            clip: true
        }

        ListView {
            Layout.fillWidth: true; Layout.fillHeight: true
            model: [8, 10, 12, 14, 6, 4]
            delegate: Rectangle {
                width: parent.width - 30; height: 200; color: sColor; radius: 15; anchors.horizontalCenter: parent.horizontalCenter
                property int gSize: modelData
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 15
                    Label { text: gSize + "x" + gSize; color: "white"; font.bold: true }
                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        model: Logic.getHistory(gSize)
                        delegate: Row {
                            spacing: 10
                            Label {
                                    text: (modelData.score !== undefined ? modelData.score : "0") + " pts"
                                    color: pColor
                                    font.bold: true
                                }
                                Label {
                                    text: modelData.date || ""
                                    color: "gray"
                                    font.pixelSize: 10
                                }
                        }
                    }
                }
            }
        }
        z: 50
    }
}
