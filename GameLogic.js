// --- GameLogic.js ---
.import QtQuick.LocalStorage 2.12 as Sql

var COLORS = ["#FF0000", "#FF7F00", "#FFFF00", "#00FF00", "#0000FF", "#4B0082", "#9400D3", "#E95420"];

var facts = [
            qsTr("Volcanoes can create 'dirty thunderstorms' with lightning in ash clouds."),
            qsTr("Amok (Amoklauf) is a syndrome: a sudden mass assault by one person."),
            qsTr("Minecraft's world is 7x larger than Earth's surface (theoretically)."),
            qsTr("In Japan, Aokigahara forest makes compasses fail due to magnetic iron."),
            qsTr("The first computer 'bug' was a real moth in a Harvard Mark II relay."),
            qsTr("Honey never expires. Edible honey was found in 3000-year-old tombs."),
            qsTr("90% of the world's data was generated in just the last two years."),
            qsTr("Ubuntu Touch uses the Lomiri operating environment."),
            qsTr("The Fairphone 5 is designed for easy repairability."),
            qsTr("The Basque language (Euskara) has no known relatives."),
            qsTr("Hash! is the sound of blocks breaking.")
];

var backgrounds = [
    { name: qsTr("Aitzgorri"), author: qsTr("Aitzol Berasategi"), source: "Imatges de Background/aitzgorri_by_Aitzol_Berasategi.jpg" },
    { name: qsTr("Picture 0B"), author: "FreeSpace", source: "Imatges de Background/Picture_0B_by_freespace.jpg"}
];

// --- DATABASE ---
function getDb() {
    return Sql.LocalStorage.openDatabaseSync("HashDB", "1.0", "Hash Game Database", 1000000);
}

function initDb() {
    var db = getDb();
    db.transaction(function(tx) {
        // 1. Таблица истории (History)
        tx.executeSql('CREATE TABLE IF NOT EXISTS History(' +
                      'id INTEGER PRIMARY KEY AUTOINCREMENT, ' +
                      'gridSize INTEGER, ' +
                      'score INTEGER, ' +
                      'date TEXT, ' +
                      'profileId INTEGER DEFAULT 1)');

        // 2. Таблица настроек (Settings)
        tx.executeSql('CREATE TABLE IF NOT EXISTS Settings(key TEXT UNIQUE, value TEXT)');

        // 3. Таблица профилей (Profiles)
        tx.executeSql('CREATE TABLE IF NOT EXISTS Profiles(' +
                      'id INTEGER PRIMARY KEY AUTOINCREMENT, ' +
                      'name TEXT, ' +
                      'nick TEXT, ' +
                      'avatar TEXT)');

        // --- ПРОВЕРКА ОБНОВЛЕНИЙ БАЗЫ (Migration) ---
        // Если база уже была, но ты добавил колонку gridSize позже
        var res = tx.executeSql("PRAGMA table_info(History)");
        var hasGridSize = false;
        var hasProfileId = false;

        for (var i = 0; i < res.rows.length; i++) {
            if (res.rows.item(i).name === "gridSize") hasGridSize = true;
            if (res.rows.item(i).name === "profileId") hasProfileId = true;
        }

        if (!hasGridSize) {
            tx.executeSql('ALTER TABLE History ADD COLUMN gridSize INTEGER DEFAULT 15');
            console.log("Column gridSize added to History");
        }
        if (!hasProfileId) {
            tx.executeSql('ALTER TABLE History ADD COLUMN profileId INTEGER DEFAULT 1');
            console.log("Column profileId added to History");
        }

        // --- ДАННЫЕ ПО УМОЛЧАНИЮ ---
        var profCheck = tx.executeSql('SELECT * FROM Profiles');
        if (profCheck.rows.length === 0) {
            tx.executeSql('INSERT INTO Profiles (name, nick, avatar) VALUES (?, ?, ?)',
                          [qsTr("New User"), "User", "default.png"]);
            tx.executeSql('INSERT OR REPLACE INTO Settings (key, value) VALUES (?, ?)',
                          ["active_profile_id", "1"]);
            console.log("Default profile created");
        }
    });
}

//History
function saveToHistory(gridSize, score) {
    var profileId = getSetting("active_profile_id", "1");
    getDb().transaction(function(tx) {
        tx.executeSql('INSERT INTO History (gridSize, score, date, profileId) VALUES (?, ?, ?, ?)',
                      [gridSize, score, new Date().toLocaleString(), parseInt(profileId)]);
    });
    // console.log("Score saved to history for profile: " + profileId);
}

function getHistory(gridSize) {
    var list = [];
    var profileId = parseInt(getSetting("active_profile_id", "1")); // Приводим к числу
    getDb().transaction(function(tx) {
        var res = tx.executeSql('SELECT score, date FROM History WHERE gridSize = ? AND profileId = ? ORDER BY score DESC LIMIT 5', [gridSize, profileId]);
        for (var i = 0; i < res.rows.length; i++) {
            // Убеждаемся, что пушим чистый объект
            list.push({
                "score": res.rows.item(i).score,
                "date": res.rows.item(i).date
            });
        }
    });
    return list;
}

// Оставь этот вариант, он правильный
function getHighScore(gridSize) {
    var hs = 0;
    var profileId = getSetting("active_profile_id", "1");
    getDb().transaction(function(tx) {
        var res = tx.executeSql('SELECT MAX(score) as top FROM History WHERE gridSize = ? AND profileId = ?', [gridSize, profileId]);
        if (res.rows.length > 0 && res.rows.item(0).top !== null) {
            hs = res.rows.item(0).top;
        }
    });
    return hs;
}

function clearAllHistory() {
    getDb().transaction(function(tx) {
        tx.executeSql('DELETE FROM History');
        tx.executeSql('DELETE FROM Settings WHERE key LIKE "session_%"');
    });
    console.log("History and sessions cleared!");
}

// --- SETTINGS ---
function saveSetting(key, value) { getDb().transaction(function(tx) { tx.executeSql('INSERT OR REPLACE INTO Settings (key, value) VALUES (?, ?)', [key, value.toString()]); }); }
function getSetting(key, defaultValue) {
    var resValue = defaultValue;
    getDb().transaction(function(tx) {
        var res = tx.executeSql('SELECT value FROM Settings WHERE key = ?', [key]);
        if (res.rows.length > 0) resValue = res.rows.item(0).value;
    });
    return (resValue === "true") ? true : (resValue === "false" ? false : resValue);
}

// --- PROFILES ---
function getProfileById(id) {
    var p = { id: id, name: qsTr("New User"), nick: "User", avatar: "default.png" };
    getDb().transaction(function(tx) {
        var res = tx.executeSql('SELECT * FROM Profiles WHERE id = ?', [id]);
        if (res.rows.length > 0) p = res.rows.item(0);
    });
    return p;
}

function getActiveProfile() { return getProfileById(getSetting("active_profile_id", "1")); }
function getProfile() { return getActiveProfile(); } // На случай если где-то вызывается без Id

function getAllProfiles() {
    var list = [];
    getDb().transaction(function(tx) {
        var res = tx.executeSql('SELECT id, name, nick, avatar FROM Profiles');
        for (var i = 0; i < res.rows.length; i++) { list.push(res.rows.item(i)); }
    });
    return list;
}

function createProfile(name, nick, avatar) {
    var newId = 0;
    getDb().transaction(function(tx) {
        var res = tx.executeSql('INSERT INTO Profiles (name, nick, avatar) VALUES (?, ?, ?)', [name, nick, avatar || "default.png"]);
        newId = res.insertId; // Получаем ID созданного профиля
    });
    return newId;
}

// --- SESSION ---
function saveBoard(size, score, model) {
    if (!model || typeof model.get !== "function") return;
    var arr = [];
    for (var i = 0; i < model.count; i++) {
        var item = model.get(i);
        arr.push(item.occupied ? item.tileColor.toString() : "");
    }
    saveSetting("session_" + size, JSON.stringify({ "score": score, "board": arr }));
}
function getSession(size) {
    var s = null;
    getDb().transaction(function(tx) {
        var res = tx.executeSql('SELECT value FROM Settings WHERE key = ?', ["session_" + size]);
        if (res.rows.length > 0 && res.rows.item(0).value) { try { s = JSON.parse(res.rows.item(0).value); } catch(e){} }
    });
    return s;
}

function clearSession(size) {
    getDb().transaction(function(tx) {
        tx.executeSql('DELETE FROM Settings WHERE key = ?', ["session_" + size]);
    });
    console.log("Session cleared for size: " + size);
}

// --- GAME LOGIC ---
function getShape(idx) {
    if (idx === 99) return [[1,1,1],[1,1,1],[1,1,1]];
    var s = [[[1,0],[1,1],[1,0]], [[1,1],[1,0]], [[1,1],[1,1]], [[1,1,1,1]], [[1],[1],[1],[1]], [[1,1,1]], [[1,0],[1,1]], [[1,1]], [[1]], [[1,1,1],[1,0,0],[1,0,0]], [[1,1,1],[0,1,0]], [[1,0,0],[0,1,0],[0,0,1]]];
    return s[idx] || [[1]];
}

function canPlace(row, col, shape, model, size) {
    if (!model || model.count === 0 || !shape || shape.length === 0) return false;
    for (var i = 0; i < shape.length; i++) {
        for (var j = 0; j < shape[i].length; j++) {
            if (shape[i][j] === 1) {
                var r = row + i, c = col + j;
                if (r < 0 || r >= size || c < 0 || c >= size) return false;
                // Клетка занята, ТОЛЬКО если она occupied И НЕ находится в процессе очистки
                var cell = model.get(r * size + c);
                if (cell.occupied && !cell.isClearing) return false;
            }
        }
    }
    return true;
}

function explicitReset(model, size) {
    if (model) {
        model.clear();
        for (var i = 0; i < size * size; i++) {
            model.append({
                "occupied": false,
                "tileColor": "transparent",
                "isGhost": false,
                "ghostColor": "transparent",
                "isClearing": false,
                "isBombaleila": false,
                "bombaleilaColor": "transparent"
            });
        }
    }
    console.log("Board explicitly reset for size: " + size);
    return 0;
}

// Исправленная Бомбалейда: помечаем, но не удаляем сразу!
function finalBombaleila(model) {
    if (!model) return;
    for (var i = 0; i < model.count; i++) {
        model.setProperty(i, "isClearing", true);
    }
}

function checkLines(model, size) {
    if (!model) return false;
    var rows = [], cols = [];
    for (var r = 0; r < size; r++) {
        var f = true;
        for (var c = 0; c < size; c++) { if (!model.get(r * size + c).occupied) { f = false; break; } }
        if (f) rows.push(r);
    }
    for (var cc = 0; cc < size; cc++) {
        var fc = true;
        for (var rr = 0; rr < size; rr++) { if (!model.get(rr * size + cc).occupied) { fc = false; break; } }
        if (fc) cols.push(cc);
    }
    if (rows.length > 0 || cols.length > 0) {
        rows.forEach(function(r) { for (var c = 0; c < size; c++) model.setProperty(r * size + c, "isClearing", true); });
        cols.forEach(function(c) { for (var r = 0; r < size; r++) model.setProperty(r * size + c, "isClearing", true); });
        return true;
    }
    return false;
}

function finalClear(model) {
    if (!model) return;
    for (var i = 0; i < model.count; i++) {
        if (model.get(i).isClearing) {
            model.setProperty(i, "occupied", false);
            model.setProperty(i, "tileColor", "transparent");
            model.setProperty(i, "isClearing", false);
        }
    }
}

function isGameOver(hModel, bModel, gridSize) {
    if (!hModel || !bModel || bModel.count === 0) return false;
    for (var i = 0; i < hModel.count; i++) {
        var hand = hModel.get(i);
        if (hand && hand.mExists) {
            var shape = getShape(hand.mShapeIndex);
            for (var r = 0; r <= gridSize - shape.length; r++) {
                for (var c = 0; c <= gridSize - (shape[0] ? shape[0].length : 1); c++) {
                    if (canPlace(r, c, shape, bModel, gridSize)) return false;
                }
            }
        }
    }
    return true;
}

function saveScore(score, gridSize) {
    var db = getDb();
    var date = new Date().toLocaleString();
    // Берем активный профиль из настроек (важно!)
    var profileId = getSetting("active_profile_id") || "1";

    db.transaction(function(tx) {
        // 1. Записываем в общую историю
        tx.executeSql('INSERT INTO History (gridSize, score, date, profileId) VALUES (?, ?, ?, ?)',
                      [gridSize, score, date, profileId]);

        // 2. Проверяем и обновляем лучший рекорд (Best Score) для этой сетки
        var key = "best_score_" + gridSize;
        var currentBest = parseInt(getSetting(key) || 0);

        if (score > currentBest) {
            saveSetting(key, score.toString());
            console.log("New record for grid " + gridSize + ": " + score);
        }
    });
}

// --- VISUALS ---
function drawGhost(row, col, shape, model, size, color) {
    if (!model || model.count === 0) return;
    for (var i = 0; i < model.count; i++) { model.setProperty(i, "isGhost", false); model.setProperty(i, "ghostColor", "transparent"); }
    if (shape && shape.length > 0 && canPlace(row, col, shape, model, size)) {
        for (var r = 0; r < shape.length; r++) {
            for (var c = 0; c < shape[r].length; c++) {
                if (shape[r][c] === 1) {
                    var idx = (row + r) * size + (col + c);
                    model.setProperty(idx, "isGhost", true);
                    model.setProperty(idx, "ghostColor", color);
                }
            }
        }
    }
}

function setRowRainbow(model, row, size, isOn) {
    if (!model || row < 0 || row >= size) return;
    for (var c = 0; c < size; c++) {
        var idx = row * size + c;
        model.setProperty(idx, "isBombaleila", isOn);
        model.setProperty(idx, "bombaleilaColor", isOn ? COLORS[row % COLORS.length] : "transparent");
    }
    if (isOn && model.get(idx).isClearing) {
        model.setProperty(idx, "occupied", false);
        model.setProperty(idx, "tileColor", "transparent");
    }
}

// Функцию очистки эффектов оставь такой:
function clearBombaleilaEffects(model) {
    if (!model) return;
    for (var i = 0; i < model.count; i++) {
        model.setProperty(i, "isBombaleila", false);
        model.setProperty(i, "bombaleilaColor", "transparent");
        if (model.get(i).isClearing) {
            model.setProperty(i, "occupied", false);
            model.setProperty(i, "tileColor", "transparent");
            model.setProperty(i, "isClearing", false);
        }
    }
}

function getRandomFact() { return facts[Math.floor(Math.random() * facts.length)]; }
function getRandomBackground() { return backgrounds[Math.floor(Math.random() * backgrounds.length)].source; }

//Others & Miscellanous
function updateProfileAvatar(profileId, newPath) {
    var db = getDb(); // Исправили с getDatabase на getDb
    db.transaction(function(tx) {
        tx.executeSql(
            "UPDATE Profiles SET avatar = ? WHERE id = ?",
            [newPath.toString(), profileId]
        );
    });
    console.log("Avatar updated in DB for ID: " + profileId + " Path: " + newPath);
}

// Пример получения профилей (убедись, что колонка avatar есть в таблице)
function getProfiles() {
    var db = getDatabase();
    var res = [];
    db.transaction(function(tx) {
        var rs = tx.executeSql("SELECT * FROM Profiles");
        for (var i = 0; i < rs.rows.length; i++) {
            res.push(rs.rows.item(i));
        }
    });
    return res;
}
