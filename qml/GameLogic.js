.pragma library

var score = 0;
var board = [];

var SHAPES = [
    [[1, 1], [1, 1]], [[1, 1, 1, 1]], [[1, 0], [1, 0], [1, 1]],
    [[0, 1, 0], [1, 1, 1]], [[1, 1, 0], [0, 1, 1]], [[1]],
    [[0, 1, 0], [1, 1, 1], [0, 1, 0]], [[1, 1, 1], [1, 0, 1], [1, 1, 1]], [[0, 0, 1], [1, 1, 0]]
];

var COLORS = ["#E95420", "#772953", "#19B6EE", "#AEA79F", "#5E2750", "#FDFD96", "#FF0000", "#FFFFFF", "#00FF00"];

var INFO_PHRASES = [
    qsTr("Volcanoes can create 'dirty thunderstorms' with lightning in ash clouds."),
    qsTr("Amok (Amoklauf) is a syndrome: a sudden mass assault by one person."),
    qsTr("Minecraft's world is 7x larger than Earth's surface (theoretically)."),
    qsTr("In Japan, Aokigahara forest makes compasses fail due to magnetic iron."),
    qsTr("The first computer 'bug' was a real moth in a Harvard Mark II relay."),
    qsTr("Honey never expires. Edible honey was found in 3000-year-old tombs."),
    qsTr("Pratfall Effect: people like you more if you make minor mistakes."),
    qsTr("90% of the world's data was generated in just the last two years."),
    qsTr("Krakatoa (1883) was so loud it was heard 4,800 km away."),
    qsTr("Bananas are berries, but strawberries are not. Botanists are wild."),
    qsTr("ICT Fact: The first hard drive (1956) held 5MB and weighed a ton.")
];

function getRandomPhrase() { return INFO_PHRASES[Math.floor(Math.random() * INFO_PHRASES.length)]; }
function getShape(index) { return SHAPES[index] || []; }
function getColor(index) { return COLORS[index] || "#FFFFFF"; }

function initGame(boardModel) {
    boardModel.clear();
    board = [];
    for (var i = 0; i < 64; i++) {
        boardModel.append({ "tileColor": "#3D3D3D", "occupied": false, "isClearing": false });
        board.push(false);
    }
    score = 0;
}

function canPlace(row, col, shapeMatrix) {
    if (!shapeMatrix || shapeMatrix.length === 0) return false;
    for (var r = 0; r < shapeMatrix.length; r++) {
        for (var c = 0; c < shapeMatrix[r].length; c++) {
            if (shapeMatrix[r][c] === 1) {
                var targetR = row + r; var targetC = col + c;
                if (targetR < 0 || targetR >= 8 || targetC < 0 || targetC >= 8) return false;
                if (board[targetR * 8 + targetC]) return false;
            }
        }
    }
    return true;
}

function placeShape(row, col, shapeMatrix, color, boardModel) {
    for (var r = 0; r < shapeMatrix.length; r++) {
        for (var c = 0; c < shapeMatrix[r].length; c++) {
            if (shapeMatrix[r][c] === 1) {
                var idx = (row + r) * 8 + (col + c);
                board[idx] = true;
                boardModel.setProperty(idx, "occupied", true);
                boardModel.setProperty(idx, "tileColor", color);
            }
        }
    }
    return checkLines(boardModel);
}

function checkLines(boardModel) {
    var rowsToClear = [], colsToClear = [];
    for (var r = 0; r < 8; r++) {
        var rFull = true;
        for (var c = 0; c < 8; c++) if (!board[r * 8 + c]) rFull = false;
        if (rFull) rowsToClear.push(r);
    }
    for (var c = 0; c < 8; c++) {
        var cFull = true;
        for (var r = 0; r < 8; r++) if (!board[r * 8 + c]) cFull = false;
        if (cFull) colsToClear.push(c);
    }

    if (rowsToClear.length > 0 || colsToClear.length > 0) {
        rowsToClear.forEach(function(r) { for (var i = 0; i < 8; i++) boardModel.setProperty(r * 8 + i, "isClearing", true); });
        colsToClear.forEach(function(c) { for (var i = 0; i < 8; i++) boardModel.setProperty(i * 8 + c, "isClearing", true); });
        score += (rowsToClear.length + colsToClear.length) * 10 + 10;
        return true;
    }
    return false;
}

function finalClear(boardModel) {
    for (var i = 0; i < 64; i++) {
        if (boardModel.get(i).isClearing) {
            board[i] = false;
            boardModel.setProperty(i, "occupied", false);
            boardModel.setProperty(i, "tileColor", "#3D3D3D");
            boardModel.setProperty(i, "isClearing", false);
        }
    }
}

function checkGameOverFinal(handModel) {
    var hasPossibleMove = false;
    for (var i = 0; i < handModel.count; i++) {
        var slot = handModel.get(i);
        if (slot && slot.mExists === true) {
            var matrix = getShape(slot.mShapeIndex);
            for (var r = 0; r < 8; r++) {
                for (var c = 0; c < 8; c++) {
                    if (canPlace(r, c, matrix)) { hasPossibleMove = true; break; }
                }
                if (hasPossibleMove) break;
            }
        }
        if (hasPossibleMove) break;
    }
    return !hasPossibleMove;
}
