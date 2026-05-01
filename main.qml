import QtQuick 2.12
import QtQuick.Window 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import "GameLogic.js" as Logic
import QtMultimedia 5.12

Window {
    id: rootWindow
    width: 420; height: 800; visible: true;
    color: isTransparentWindow ? "transparent" : "#300a24"
    title: qsTr("Hash! Block Blast game clone")

    // --- Свойства (Твой арсенал) ---
    property int gridSize: 10
    property int currentScore: 0
    property var activeShape: []
    property int activeColorIdx: 0
    property int currentRainbowRow: -1
    property bool isGameOverState: false
    property string nextInfoText: ""
    property bool wikiUnlocked: true
    property bool useBombaleila: true
    property bool showFacts: true
    property bool showBackground: true
    property bool isTransparentWindow: false

    property int highScore: 0

    // Глобальный объект профиля для синхронизации
    property var activeProfile: ({"name": "Guest", "nick": "Guest"})

    // --- Обработка выхода ---
    Component.onDestruction: {
        if (currentScore > 0) {
            Logic.saveBoard(gridSize, currentScore, boardModel);
            Logic.saveSetting("lastGridSize", gridSize);
            // ВОТ ЭТОГО НЕ ХВАТАЛО:
            if (typeof Logic.saveToHistory === "function") {
                Logic.saveToHistory(gridSize, currentScore);
            }
        }
    }

    Audio {
        id: game_over_SFX
        source: "Sounds/game_over.wav"
        volume: 1
    }

    // --- Диалог восстановления (Тот самый) ---
    Dialog {
        id: resumeDialog
        anchors.centerIn: parent
        width: 320; height: 200; modal: true
        standardButtons: Dialog.No | Dialog.Yes

        background: Rectangle {
            color: "#1A1A1A"; radius: 15
            border.color: "#E95420"; border.width: 2
        }

        contentItem: Label {
            text: qsTr("Unfinished game found.\nContinue with your progress?")
            color: "white"; font.pixelSize: 16
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
        }

        onAccepted: {
            Qt.callLater(rootWindow.safeRestore);
            Qt.callLater(rootWindow.updateGameStats);
        }

//        onAccepted: {
//            var saved = Logic.getSession(rootWindow.gridSize);
//            if (saved && saved.board) {
//                rootWindow.currentScore = saved.score;
//                for (var i = 0; i < saved.board.length; i++) {
//                    var storedColor = saved.board[i];
//                    var isOccupied = (typeof storedColor === "string" && storedColor.length > 0);
//                    boardModel.setProperty(i, "occupied", isOccupied);
//                    boardModel.setProperty(i, "tileColor", isOccupied ? storedColor : "transparent");
//                }
//            }
//        }
    }

    ListModel { id: boardModel }
    ListModel { id: handModel }

    // --- Перестройка доски ---
    onGridSizeChanged: {
        // Прокс советует: не чистим, если идет процесс восстановления
        if (resumeDialog.opened) return;

        console.log("Rebuilding board for size:", gridSize);
        isGameOverState = false;
        boardModel.clear();
        for (var i = 0; i < gridSize * gridSize; i++) {
            boardModel.append({
                "occupied": false,
                "tileColor": "transparent",
                "isGhost": false,
                "ghostColor": "transparent",
                "isClearing": false,
                "isBombaleila": false,
                "bombaleilaColor": "transparent"
            });
        }
        generateHand();
    }

    // --- Таймеры и функции (Всё на месте) ---
    Timer {
        id: resetDelayTimer; interval: 50; repeat: false
        onTriggered: {
            if (Logic) {
                boardModel.clear();
                currentScore = Logic.explicitReset(boardModel, gridSize);
                generateHand();
            }
        }
    }
    function safeRestore() {
        var saved = Logic.getSession(rootWindow.gridSize);
        if (saved && saved.board) {
            // Если модель ещё не догнала размер данных — ждём
            if (boardModel.count !== saved.board.length) {
                console.log("Waiting for model to resize...");
                return;
            }

            rootWindow.currentScore = saved.score;
            for (var i = 0; i < saved.board.length; i++) {
                var storedColor = saved.board[i];
                var isOccupied = (storedColor !== "" && storedColor !== "transparent");
                boardModel.setProperty(i, "occupied", isOccupied);
                boardModel.setProperty(i, "tileColor", isOccupied ? storedColor : "transparent");
            }
            console.log("Board restored without errors!");
        }
    }

    function restartGame() {
        isGameOverState = false;
        currentRainbowRow = -1;

        handModel.clear();

        // Очищаем сессию в базе, чтобы при перезагрузке диалог не вылезал
            Logic.clearSession(gridSize);

            currentScore = 0; // Не забудь обнулить счет здесь

        rainbowStepTimer.stop();
        handModel.clear();
        resetDelayTimer.start();
    }

    function generateHand() {
        handModel.clear();
        for (var i = 0; i < 3; i++) {
            var bombChance = (1 / rootWindow.gridSize) * 0.5;
            var isBomb = Math.random() < bombChance;
            var shapeIdx = isBomb ? 99 : Math.floor(Math.random() * 10);
            if (isBomb) console.log("BOOM! Bomb generated!");
            handModel.append({ "mShapeIndex": shapeIdx, "mExists": true });
        }
    }

    function updateGameStats() {
        // Получаем актуальный ID из базы ПЕРЕД тем как брать рекорд
        var activeId = Logic.getSetting("active_profile_id", "1");
        highScore = Logic.getHighScore(gridSize); // Logic.getHighScore уже использует активный ID

        var profile = Logic.getProfileById(activeId);
        if (profile) activeProfile = profile;
    }

    Timer {
        id: logTimer
        interval: 30000
        repeat: true
        running: true
        onTriggered: console.log("Stats updated for profile ID:", updateGameStats.activeId, "Best score:", highScore);
    }

    Timer {
        id: clearTimer; interval: 350
        onTriggered: {
            if (Logic) {
                Logic.finalClear(boardModel);
                // ПРИВЕЛИ К СТАНДАРТУ: Size, Score, Model
                Logic.saveBoard(gridSize, currentScore, boardModel);
                isGameOverState = Logic.isGameOver(handModel, boardModel, gridSize);
            }
        }
    }

    Timer {
        id: rainbowStepTimer; interval: 30; repeat: true
        onTriggered: {
            Logic.setRowRainbow(boardModel, currentRainbowRow, gridSize, false);
            currentRainbowRow++;
            if (currentRainbowRow < gridSize) {
                Logic.setRowRainbow(boardModel, currentRainbowRow, gridSize, true);
            } else {
                stop();
                currentRainbowRow = -1;
                Logic.clearBombaleilaEffects(boardModel);
            }
        }
    }


    // --- Навигация и профиль ---
    StackView {
        id: mainStack
        anchors.fill: parent
        initialItem: gamePage
        onDepthChanged: {
                if (depth === 1) {
                    // Мы вернулись на главную страницу игры
                    rootWindow.updateGameStats();
                }
            }
        //onDepthChanged: if (depth === 1) refreshActiveProfile();
    }

    function refreshActiveProfile() {
        var activeId = Logic.getSetting("active_profile_id", "1");
        var profile = Logic.getProfileById(activeId);
        if (profile) {
            rootWindow.activeProfile = profile; // Обновляем глобальный объект
            rootWindow.nextInfoText = "Welcome back, " + profile.name;
        }
    }

    // --- Главная страница ---
    Component {
        id: gamePage
        Page {
            id: internalPage
            background: Rectangle { color: "transparent" }

            Image {
                id: mainBackground
                anchors.fill: parent; visible: rootWindow.showBackground
                source: {
                    var src = Logic.getRandomBackground();
                    // Если путь не начинается с file:// и не встроен в qrc,
                    // помогаем QML найти его в папке с экзешником
                    return (src.indexOf(":") === -1) ? "file:///" + src : src;
                }
                fillMode: Image.PreserveAspectCrop; opacity: 0.4; z: -1
                Behavior on source {
                    SequentialAnimation {
                        NumberAnimation { target: mainBackground; property: "opacity"; to: 0; duration: 500 }
                        PropertyAction { target: mainBackground; property: "source" }
                        NumberAnimation { target: mainBackground; property: "opacity"; to: 0.4; duration: 500 }
                    }
                }
            }

            Timer {
                interval: 3000; running: rootWindow.showBackground; repeat: true
                onTriggered: mainBackground.source = Logic.getRandomBackground()
            }

            Column {
                anchors.fill: parent; anchors.margins: 20; spacing: 15

                // Инфо-бар
                Text {
                    id: infoBar; width: parent.width; height: 40
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
                    color: "#888a85"; font.pixelSize: 13; font.italic: true
                    text: rootWindow.nextInfoText || qsTr("Loading facts...")
                    Behavior on opacity { NumberAnimation { duration: 500 } }

                    Timer {
                        id: factTimer; interval: 10000; running: true; repeat: true
                        onTriggered: { infoBar.opacity = 0; changeFactDelay.start(); }
                    }
                    Timer {
                        id: changeFactDelay; interval: 500
                        onTriggered: {
                            if (Logic) {
                                infoBar.text = Logic.getRandomFact();
                                infoBar.opacity = 1;
                            }
                        }
                    }
                }

                // Счёт и Кнопки
                RowLayout {
                    width: parent.width
                    Column {
                        Layout.fillWidth: true
                        Text { text: rootWindow.currentScore; color: "white"; font.pixelSize: 45; font.bold: true }
                        Text { text: qsTr("BEST: ") + rootWindow.highScore; color: "#E95420"; font.bold: true }
                    }
                    ToolButton { text: "🏆"; onClicked: mainStack.push("HighscoresPage.qml"); background: Rectangle {anchors.fill: parent; color: "transparent"} }
                    ToolButton { text: "⚙️"; onClicked: mainStack.push("SettingsPage.qml"); background: Rectangle {anchors.fill: parent; color: "transparent"} }
                }

                // Игровое поле
                Rectangle {
                    id: boardRect; width: parent.width; height: width; color: "#1A1A1A"; radius: 12
                    property real cellW: (width - (gridSize * 2 + 10)) / gridSize

                    Grid {
                        id: gameGrid; anchors.centerIn: parent; columns: rootWindow.gridSize; spacing: 2
                        Repeater {
                            model: boardModel
                            delegate: Rectangle {
                                width: boardRect.cellW; height: width; radius: 3; color: "#252525"
                                Rectangle {
                                    anchors.fill: parent; radius: 3; opacity: model.isClearing ? 0 : 1
                                    color: model.isBombaleila ? model.bombaleilaColor : (model.occupied ? model.tileColor : "transparent")
                                    visible: model.occupied || model.isBombaleila || model.isClearing
                                    Behavior on opacity { NumberAnimation { easing.type: Easing.InOutQuad; duration: 200 } }
                                }
                                Rectangle {
                                    anchors.fill: parent; color: model.ghostColor; opacity: 0.3
                                    visible: (typeof model.isGhost !== "undefined") && model.isGhost && !model.occupied; radius: 3
                                }
                            }
                        }
                    }
                }

                // Рука (Фигуры)
                Row {
                    width: parent.width; height: 140; spacing: 10
                    Repeater {
                        model: handModel
                        delegate: Item {
                            id: handDelegate; width: (parent.width - 20) / 3; height: 140; visible: model.mExists
                            property var shapeData: (model.mExists && Logic) ? Logic.getShape(model.mShapeIndex) : []

                            Item {
                                anchors.centerIn: parent; scale: 0.45
                                Column {
                                    spacing: 4
                                    Repeater {
                                        model: handDelegate.shapeData ? handDelegate.shapeData.length : 0
                                        Row {
                                            property int rIdx: index; spacing: 4
                                            Repeater {
                                                model: handDelegate.shapeData[rIdx] ? handDelegate.shapeData[rIdx].length : 0
                                                Rectangle {
                                                    width: 40; height: 40; radius: 5
                                                    color: handDelegate.shapeData[rIdx][index] ? (mShapeIndex === 99 ? Logic.COLORS[(rIdx+index)%7] : Logic.COLORS[mShapeIndex % 8]) : "transparent"
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent; enabled: !rootWindow.isGameOverState && model.mExists
                                onPressed: {

//                                    proxy.width = (activeShape[0].length * boardRect.cellW);
//                                    proxy.height = (activeShape.length * boardRect.cellW);

                                    activeShape = handDelegate.shapeData;

                                    activeShape = handDelegate.shapeData;
                                    activeColorIdx = model.mShapeIndex;
                                    var p = mapToItem(internalPage, mouse.x, mouse.y);
                                    proxy.x = p.x - (proxy.width / 2);
                                    proxy.y = p.y - (proxy.height / 2);
                                    proxy.visible = true;
                                }
                                onPositionChanged: {
                                    var p = mapToItem(internalPage, mouse.x, mouse.y);
                                    proxy.x = p.x - (proxy.width / 2);
                                    proxy.y = p.y - (proxy.height / 2);
                                    var bP = proxy.mapToItem(boardRect, 0, 0);
                                    var gr = Math.round(bP.y / boardRect.cellW);
                                    var gc = Math.round(bP.x / boardRect.cellW);
                                    if (Logic) Logic.drawGhost(gr, gc, activeShape, boardModel, gridSize, activeColorIdx === 99 ? "#44FFFFFF" : Logic.COLORS[activeColorIdx % 8]);
                                }
                                onReleased: {
                                    proxy.visible = false;
                                    if (!Logic) return;
                                    Logic.drawGhost(-1, -1, [], boardModel, gridSize, "");
                                    var bP = proxy.mapToItem(boardRect, 0, 0);
                                    var r = Math.round(bP.y / boardRect.cellW);
                                    var c = Math.round(bP.x / boardRect.cellW);

                                    if (activeColorIdx === 99) {
                                        Logic.finalBombaleila(boardModel);
                                        currentScore += 500;
                                        currentRainbowRow = -1;
                                        rainbowStepTimer.start();
                                        handModel.setProperty(index, "mExists", false);
                                    } else if (Logic.canPlace(r, c, activeShape, boardModel, gridSize)) {
                                        for (var i = 0; i < activeShape.length; i++) {
                                            for (var j = 0; j < activeShape[i].length; j++) {
                                                if (activeShape[i][j] === 1) {
                                                    var idx = (r + i) * gridSize + (c + j);
                                                    boardModel.setProperty(idx, "occupied", true);
                                                    boardModel.setProperty(idx, "tileColor", Logic.COLORS[activeColorIdx % 8]);
                                                }
                                            }
                                        }
                                        handModel.setProperty(index, "mExists", false);
                                        currentScore += 10;
                                        if (Logic.checkLines(boardModel, gridSize)) {
                                            currentScore += 150;
                                            clearTimer.start();
                                        }
                                    }

                                    var exists = 0;
                                    for (var k = 0; k < handModel.count; k++) if (handModel.get(k).mExists) exists++;
                                    if (exists === 0) generateHand();

                                    if (Logic && Logic.isGameOver(handModel, boardModel, gridSize)) {
                                            isGameOverState = true;
                                            game_over_SFX.play(); // Кста, добавил звук в лог
                                        Logic.clearSession(gridSize);
                                        }

                                        // ВОТ ТУТ ОБНОВЛЯЕМ РЕКОРД
                                        Qt.callLater(function() {
                                            Logic.saveBoard(gridSize, currentScore, boardModel);
                                            // Если текущий счет больше старого рекорда - сохраняем и обновляем текст
                                            if (currentScore > highScore) {
                                                 Logic.saveToHistory(gridSize, currentScore); // Сразу пишем в базу
                                                 rootWindow.updateGameStats(); // И обновляем свойство highScore
                                            }
                                        });
                                }
                            }
                        }
                    }
                }
            }

            // Прокси (Тащилка)
            Item {
                id: proxy; visible: false; z: 1000
                width: (activeShape && activeShape[0]) ? activeShape[0].length * boardRect.cellW : 0
                height: activeShape ? activeShape.length * boardRect.cellW : 0
                Column {
                    Repeater {
                        model: activeShape ? activeShape.length : 0
                        Row {
                            property int rowI: index
                            Repeater {
                                model: (activeShape && activeShape[rowI]) ? activeShape[rowI].length : 0
                                Rectangle {
                                    width: boardRect.cellW; height: width; radius: 4
                                    color: activeShape[rowI][index] ? (activeColorIdx === 99 ? Logic.COLORS[(rowI+index)%7] : Logic.COLORS[activeColorIdx % 8]) : "transparent"
                                }
                            }
                        }
                    }
                }
            }

            // GameOver Оверлей
            Rectangle {
                id: gameOverOverlay; anchors.fill: parent; color: "#F2202020"
                visible: rootWindow.isGameOverState; z: 5000
                Column {
                    anchors.centerIn: parent; spacing: 30
                    Text { text: qsTr("GAME OVER"); color: "white"; font.pixelSize: 48; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                    Text { text: qsTr("Score: ") + currentScore; color: "#E95420"; font.pixelSize: 32; anchors.horizontalCenter: parent.horizontalCenter }
                    Button {
                        id: try_again_button; text: qsTr("TRY AGAIN"); width: 150; height: 50; anchors.horizontalCenter: parent.horizontalCenter
                        onClicked: rootWindow.restartGame()
                        background: Rectangle {
                            color: "transparent"; border.width: 2; border.color: try_again_button.down ? "orange" : "lime"; radius: 5
                        }
                        contentItem: Text {
                            text: try_again_button.text; color: try_again_button.down ? "orange" : "lime"
                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

            }
        }
    }

    // --- Загрузка при старте ---
    Component.onCompleted: {
        Logic.initDb();
        rootWindow.showBackground = Logic.getSetting("showBackground", true);
        rootWindow.showFacts = Logic.getSetting("showFacts", true);
        rootWindow.useBombaleila = Logic.getSetting("useBombaleila", true);

        var lastSize = Logic.getSetting("lastGridSize", "8");
        rootWindow.gridSize = parseInt(lastSize);

        // Сначала обновляем профиль
        refreshActiveProfile();
        updateGameStats();

        // Проверяем сессию
        var saved = Logic.getSession(rootWindow.gridSize);
        if (saved && saved.score > 0) {
            resumeDialog.open();
        }
    }
}
