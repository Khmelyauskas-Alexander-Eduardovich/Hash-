import QtQuick 2.12
import QtQuick.Window 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import "GameLogic.js" as Logic

Page {
    id: settingsPage
    background: Rectangle { color: "#300a24" }

    header: ToolBar {
        height: 60
        background: Rectangle { color: "#1A1A1A" }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10

            // Круглая кнопка без palette
            Button {
                id: backBtn
                width: 40; height: width
                text: "‹"
                onClicked: mainStack.pop()

                contentItem: Text {
                    text: backBtn.text
                    color: "white"
                    font.pixelSize: 30
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    //color: backBtn.down ? "#3d3b42" : "#2B2930"
                    radius: width + height / 2
                }
            }

            Label {
                text: qsTr("Settings")
                color: "white"; font.pixelSize: 20
                Layout.alignment: Qt.AlignHCenter
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
            }

            // Пустой элемент для баланса RowLayout
            Item { width: 40; height: 40 }
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: settingsColumn.height + 100
        clip: true

        Column {
            id: settingsColumn
            width: parent.width - 40
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 20
            topPadding: 20

            // --- DISPLAY ---
            Label { text: qsTr("Display Settings"); color: "#E95420"; font.bold: true }

            Switch {
                id: fullScreenSwitch
                text: qsTr("Fullscreen")
                checked: rootWindow.visibility === Window.FullScreen
                onToggled: {
                    rootWindow.visibility = checked ? Window.FullScreen : Window.Windowed
                    Logic.saveSetting("fullscreen", checked)
                }
            }

            Switch {
               id: transparentSwitchBackG
                text: qsTr("Transparent Window")
                checked: rootWindow.isTransparentWindow
                onToggled: {
                    rootWindow.isTransparentWindow = checked
                    Logic.saveSetting("transparent", checked)
                }
            }

            // --- GAMEPLAY ---
            Label { text: qsTr("Gameplay"); color: "#E95420"; font.bold: true }

            ComboBox {
                id: gridCombo
                width: parent.width
                // Блокируем, если игра в процессе
                enabled: rootWindow.currentScore === 0

                opacity: enabled ? 1.0 : 0.5 // Визуально показываем, что он закрыт

                model: [qsTr("Easy (8x8)"), qsTr("Medium (10x10)"), qsTr("Hard (12x12)"), qsTr("Extreme (14x14)"), qsTr("Insane (6x6)"), qsTr("Extravagant (4x4)")]
                currentIndex: rootWindow.gridSize === 8 ? 0 : rootWindow.gridSize === 10 ? 1 : rootWindow.gridSize === 12 ? 2 : rootWindow.gridSize === 14 ? 3 : rootWindow.gridSize === 6 ? 4 : rootWindow.gridSize === 4 ? 5 : 6

                // Добавь подсказку, почему нельзя менять
                ToolTip.visible: hovered && !enabled
                ToolTip.text: qsTr("Finish current game to change difficulty")

                onActivated: {
                    var newS = 8;
                    if (index === 1) newS = 10;
                    else if (index === 2) newS = 12;
                    else if (index === 3) newS = 14;
                    else if (index === 4) newS = 6;
                    else if (index === 5) newS = 4;

                    rootWindow.gridSize = newS;
                    Logic.saveSetting("lastGridSize", newS);
                    rootWindow.restartGame();
                    mainStack.pop();
                }
            }

            // --- EFFECTS ---
            Label { text: qsTr("Effects"); color: "#E95420"; font.bold: true }

            Switch {
                text: qsTr("Enable 'Bombaleila' Rainbow")
                checked: rootWindow.useBombaleila
                onToggled: {
                    rootWindow.useBombaleila = checked
                    Logic.saveSetting("useBombaleila", checked)
                }
            }

            Switch {
                text: qsTr("Show Facts & Lore")
                checked: rootWindow.showFacts
                onToggled: {
                    rootWindow.showFacts = checked
                    Logic.saveSetting("showFacts", checked)
                }
            }

            // --- VISUALS ---
            Label { text: qsTr("Visuals"); color: "#E95420"; font.bold: true }

            Switch {
                text: qsTr("Show Background Image")
                checked: rootWindow.showBackground
                onToggled: {
                    rootWindow.showBackground = checked
                    Logic.saveSetting("showBackground", checked)
                }
            }

            // --- DANGER ZONE ---
            Item { width: 1; height: 20 } // Пробел

            Button {
                id: resetBtn
                text: qsTr("RESET ALL SCORES")
                width: parent.width
                height: 50

                contentItem: Text {
                    text: resetBtn.text
                    color: "white"
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    color: resetBtn.down ? "#ba431a" : "#E95420"
                    radius: 10
                }

                onClicked: {
                    Logic.clearAllHistory();
                    rootWindow.restartGame();
                    mainStack.pop();
                }
            }

            Label {
                text: "v1.0.4 - Xarmbrassádora Edition"
                color: "#444"
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 10
            }
        }
    }
}
