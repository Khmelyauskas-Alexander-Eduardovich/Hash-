import QtQuick 2.12
import QtQuick.Controls 2.12
import Qt.labs.folderlistmodel 2.12

Dialog {
    id: avatarPickerDialog
    title: qsTr("Select Avatar")
    modal: true
    anchors.centerIn: parent
    width: parent.width * 0.9
    height: parent.height * 0.8

    signal avatarSelected(string selectedUrl)

    background: Rectangle {
        color: "#1A1A1A"
        radius: 10
        border.color: "#E95420"
        border.width: 2
    }

    FolderListModel {
        id: folderModel
        folder: "file:///" + appPath
        // Фильтры работают только на файлы, папки показываются всегда из-за showDirs
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.svg"]
        showDirs: true
        showDotAndDotDot: true
    }

    contentItem: Column {
        spacing: 5

        Label {
            text: folderModel.folder.toString().replace("file:///", "")
            width: parent.width
            color: "#666"
            font.pixelSize: 9
            elide: Text.ElideLeft
            horizontalAlignment: Text.AlignHCenter
        }

        GridView {
            id: avatarGrid
            width: parent.width
            height: parent.height - 60
            model: folderModel
            clip: true
            cellWidth: width / 3
            cellHeight: cellWidth + 30

            delegate: Item {
                width: avatarGrid.cellWidth
                height: avatarGrid.cellHeight

                property bool isReady: model.fileName !== undefined

                Column {
                    anchors.fill: parent
                    anchors.margins: 5

                    Rectangle {
                        width: parent.width
                        height: parent.width
                        radius: model.fileIsDir ? 8 : width / 2
                        color: "#252525"
                        border.color: "#E95420"
                        border.width: model.fileIsDir ? 1 : 2
                        clip: true

                        // ИКОНКИ ПАПОК (Вернул!)
                        Text {
                            anchors.centerIn: parent
                            text: model.fileName === ".." ? "⬅️" : (model.fileIsDir ? "📁" : "")
                            visible: model.fileIsDir
                            font.pixelSize: 32
                        }

                        Image {
                            anchors.fill: parent
                            // Используем model.fileUrl, но проверяем его на существование
                            source: (typeof model.fileUrl !== "undefined" && !model.fileIsDir) ? model.fileUrl : "qrc:/default.png"
                            visible: !model.fileIsDir
                            fillMode: Image.PreserveAspectCrop
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (!isReady) return;

                                if (model.fileIsDir) {
                                    if (model.fileName === "..") {
                                        console.log("Прыгаем вверх");
                                        folderModel.folder = folderModel.parentFolder;
                                    } else {
                                        // СОБИРАЕМ ПУТЬ ВРУЧНУЮ ДЛЯ КОРНЯ C:
                                        var currentFolder = folderModel.folder.toString();
                                        if (!currentFolder.endsWith("/")) currentFolder += "/";

                                        // Если fileUrl подвел, берем имя файла и клеим к текущей папке
                                        var nextStep = (typeof model.fileUrl !== "undefined" && model.fileUrl !== null)
                                                        ? model.fileUrl.toString()
                                                        : currentFolder + model.fileName;

                                        console.log("Пытаемся зайти в: " + nextStep);
                                        folderModel.folder = nextStep;
                                    }
                                } else {
                                    // ЛОГИКА ДЛЯ ФАЙЛОВ
                                    console.log("Клик по файлу: " + model.fileName)

                                    var path = ""
                                    // Пробуем все варианты достать путь
                                    if (typeof model.fileUrl !== "undefined" && model.fileUrl !== null) {
                                        path = model.fileUrl.toString()
                                    } else if (typeof model.filePath !== "undefined") {
                                        path = "file:///" + model.filePath
                                    }

                                    if (path !== "") {
                                        console.log("ФИНАЛЬНЫЙ ПУТЬ ОТПРАВКИ: " + path)
                                        avatarPickerDialog.avatarSelected(path)
                                        avatarPickerDialog.close()
                                    } else {
                                        console.log("ОШИБКА: Не удалось получить путь к файлу " + model.fileName)
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        text: model.fileName
                        width: parent.width
                        color: "white"
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }
    }

    footer: DialogButtonBox {
        background: Rectangle { color: "transparent" }
        Button {
            text: qsTr("Cancel")
            onClicked: avatarPickerDialog.close()
        }
    }
}
