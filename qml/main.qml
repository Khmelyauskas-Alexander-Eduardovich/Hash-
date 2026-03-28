import QtQuick 2.12
import QtQuick.Window 2.12
import QtQuick.LocalStorage 2.12
import "GameLogic.js" as Logic

Window {
    id: root
    width: 400; height: 750; visible: true
    color: "#300a24"
    title: qsTr("Hash Game")

    // --- СВОЙСТВА ---
    readonly property int cellSize: Math.max(10, Math.floor((root.width - 60) / 8))
    property int currentScore: 0
    property int bestScore: 0
    property string nextInfoText: ""
    property bool wikiUnlocked: false

    ListModel { id: boardModel }
    ListModel { id: handModel }

    // --- АНИМАЦИИ И ТАЙМЕРЫ ---
    SequentialAnimation {
        id: fadeInfoAnim
        NumberAnimation { target: infoBar; property: "opacity"; to: 0; duration: 250 }
        PropertyAction { target: infoBar; property: "text"; value: root.nextInfoText }
        NumberAnimation { target: infoBar; property: "opacity"; to: 1; duration: 250 }
    }

    function showInfo(msg) {
        root.nextInfoText = msg;
        fadeInfoAnim.restart();
    }

    Timer {
        id: autoFactTimer
        interval: 10000; repeat: true; running: false
        onTriggered: if (root.wikiUnlocked) showInfo(Logic.getRandomPhrase())
    }

    Timer { id: resetInfoTimer; interval: 6000; onTriggered: showInfo(qsTr("Hash.JasonWalt_Bab@.click")) }
    Timer { id: clearDelayTimer; interval: 400; onTriggered: { Logic.finalClear(boardModel); checkGameState(); } }
    Timer { id: gameOverCheckTimer; interval: 500; onTriggered: { if (Logic.checkGameOverFinal(handModel)) gameOverScreen.visible = true; } }

    // --- ИНТЕРФЕЙС ---
    Column {
        anchors.fill: parent; anchors.margins: 20; spacing: 15

        Text {
            text: qsTr("WIKI"); color: "white"; font.pixelSize: 18; font.bold: true
            MouseArea { anchors.fill: parent; onClicked: wikiScreen.visible = true }
        }

        Column {
            width: parent.width; spacing: 5
            Text { text: root.currentScore; color: "white"; font.pixelSize: 55; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
            Text { text: qsTr("BEST: ") + root.bestScore; color: "#AEA79F"; font.pixelSize: 18; anchors.horizontalCenter: parent.horizontalCenter }
        }

        // ПОЛЕ
        Rectangle {
            id: boardRect; width: (cellSize + 2) * 8; height: width
            color: "#1A1A1A"; radius: 10; anchors.horizontalCenter: parent.horizontalCenter
            Grid {
                id: boardGrid; anchors.centerIn: parent; columns: 8; spacing: 2
                Repeater {
                    model: boardModel
                    delegate: Rectangle {
                        id: tile; width: root.cellSize; height: root.cellSize; color: model.tileColor; radius: 4
                        Behavior on color { ColorAnimation { duration: 200 } }
                        SequentialAnimation on opacity {
                            running: model.isClearing
                            NumberAnimation { to: 0.2; duration: 150 }
                            NumberAnimation { to: 1.0; duration: 150 }
                            NumberAnimation { to: 0; duration: 100 }
                            onStopped: { tile.opacity = 1.0; }
                        }
                    }
                }
            }
        }

        // РУКА
        Row {
            id: handRow; width: parent.width; height: 130; spacing: 10
            Repeater {
                model: handModel
                delegate: Item {
                    id: slot; width: (handRow.width - 20) / 3; height: 120
                    readonly property var curMat: Logic.getShape(mShapeIndex)
                    readonly property string curClr: Logic.getColor(mShapeIndex)

                    Column {
                        anchors.centerIn: parent; spacing: 2; visible: mExists
                        Repeater {
                            model: slot.curMat.length
                            Row { property int rIdx: index; spacing: 2
                                Repeater { model: slot.curMat[rIdx].length
                                    Rectangle { width: Math.max(4, root.cellSize / 4); height: width; radius: 2
                                        color: slot.curMat[rIdx][index] === 1 ? slot.curClr : "transparent" }
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressed: {
                            if(mExists) {
                                globalProxy.activeMatrix = slot.curMat; globalProxy.currentColor = slot.curClr
                                globalProxy.activeSlotIndex = index
                                var clickP = mapToItem(root.contentItem, mouse.x, mouse.y)
                                var slotP = slot.mapToItem(root.contentItem, 0, 0)
                                globalProxy.dragOffsetX = clickP.x - slotP.x; globalProxy.dragOffsetY = clickP.y - slotP.y
                                globalProxy.x = clickP.x - globalProxy.dragOffsetX; globalProxy.y = clickP.y - globalProxy.dragOffsetY
                                globalProxy.visible = true
                            } else {
                                showInfo(qsTr("New shapes appear only when you use all 3!"));
                                resetInfoTimer.restart();
                                mouse.accepted = false;
                            }
                        }
                        onPositionChanged: if(globalProxy.visible) {
                            var p = mapToItem(root.contentItem, mouse.x, mouse.y)
                            globalProxy.x = p.x - globalProxy.dragOffsetX; globalProxy.y = p.y - globalProxy.dragOffsetY
                        }
                        onReleased: if(globalProxy.visible) {
                            globalProxy.visible = false
                            var pos = globalProxy.mapToItem(boardGrid, 0, 0)
                            var col = Math.round(pos.x / (root.cellSize + 2)), row = Math.round(pos.y / (root.cellSize + 2))
                            if (Logic.canPlace(row, col, globalProxy.activeMatrix)) {
                                var hasLines = Logic.placeShape(row, col, globalProxy.activeMatrix, globalProxy.currentColor, boardModel)
                                root.currentScore = Logic.score
                                handModel.setProperty(globalProxy.activeSlotIndex, "mExists", false)

                                if (hasLines) {
                                    if (!root.wikiUnlocked) {
                                        root.wikiUnlocked = true;
                                        showInfo(qsTr("World Wiki Unlocked! New facts every 10s."));
                                        autoFactTimer.start();
                                    }
                                    clearDelayTimer.restart();
                                } else {
                                    checkGameState();
                                }
                            }
                            globalProxy.x = -1000
                        }
                    }
                }
            }
        }

        Text {
            id: infoBar; text: qsTr("Hash.JasonWalt_Bab@.click"); width: parent.width; font.pixelSize: 14; color: "#AEA79F"
            wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; opacity: 1
        }
    }

    // Proxy, Wiki и Game Over (без изменений)
    Item {
        id: globalProxy; visible: false; z: 5000; property var activeMatrix: []; property string currentColor: "white"; property int activeSlotIndex: -1
        property real dragOffsetX: 0; property real dragOffsetY: 0
        Column { spacing: 2; Repeater { model: globalProxy.activeMatrix.length
                Row { property int rIdx: index; spacing: 2; Repeater { model: globalProxy.activeMatrix[rIdx].length
                            Rectangle { width: root.cellSize - 2; height: root.cellSize - 2; radius: 4; color: globalProxy.activeMatrix[rIdx][index] === 1 ? globalProxy.currentColor : "transparent" }
                } }
        } }
    }

    Rectangle {
        id: wikiScreen; anchors.fill: parent; color: "#300a24"; visible: false; z: 8000
        Column { anchors.fill: parent; anchors.margins: 30; spacing: 20
            Text { text: qsTr("WORLD WIKI"); color: "white"; font.pixelSize: 32; font.bold: true }
            Text { text: qsTr("Clear your first line to unlock WIKI!"); color: "#AEA79F"; font.pixelSize: 16 }
            Rectangle { width: 100; height: 40; color: "#E95420"; radius: 5; Text { anchors.centerIn: parent; text: qsTr("BACK"); color: "white" }
                MouseArea { anchors.fill: parent; onClicked: wikiScreen.visible = false } }
        }
    }

    Rectangle {
        id: gameOverScreen; anchors.fill: parent; color: "#F0121212"; visible: false; z: 9999
        Column { anchors.centerIn: parent; spacing: 30
            Text { text: qsTr("GAME OVER"); color: "white"; font.pixelSize: 50; font.bold: true }
            Rectangle { width: 150; height: 50; color: "#E95420"; radius: 10; Text { anchors.centerIn: parent; text: qsTr("RETRY"); color: "white" }
                MouseArea { anchors.fill: parent; onClicked: restartGame() } }
        }
    }

    function checkGameState() {
        var count = 0; for(var i=0; i<handModel.count; i++) if(handModel.get(i).mExists === true) count++;
        if(count === 0) generateHand(); else gameOverCheckTimer.restart();
    }

    function generateHand() {
        handModel.clear();
        for(var i=0; i<3; i++) {
            var r = Math.floor(Math.random() * Logic.SHAPES.length);
            handModel.append({ "mShapeIndex": r, "mExists": true });
        }
        gameOverCheckTimer.restart();
    }

    function restartGame() {
        Logic.initGame(boardModel);
        root.currentScore = 0;
        root.wikiUnlocked = false;
        autoFactTimer.stop();
        generateHand();
        gameOverScreen.visible = false;
        showInfo(qsTr("Hash.JasonWalt_Bab@.click"));
    }

    Component.onCompleted: restartGame()
}
