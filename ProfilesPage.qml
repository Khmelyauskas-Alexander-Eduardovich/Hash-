import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtQuick.Dialogs 1.3
import "GameLogic.js" as Logic

Page {
    id: profilesPage
    background: Rectangle { color: "#300a24" }
    property bool isNewProfile: true
    property var currentProfile: ({ "id": 0, "name": "", "nick": "", "avatar": "" })

    AvatarPicker {
            id: customAvatarPicker
            onAvatarSelected: {
                console.log("ПРИНЯТО В PROFILES: " + selectedUrl);
                // Обновляем визуально (используем ID 'prev' из твоего Rectangle)
                prev.source = selectedUrl;
                // Сохраняем в базу
                Logic.updateProfileAvatar(currentProfile.id, selectedUrl);
            }
        }

        // Пример кнопки вызова
        Button {
            id: changeAvatarButton
            text: qsTr("Change Avatar")
            onClicked: customAvatarPicker.open()

            background: Rectangle {
                color: changeAvatarButton.pressed ? "#C14316" : "#E95420"
                radius: 5
            }
            contentItem: Text {
                text: changeAvatarButton.text
                color: "white"
                horizontalAlignment: Text.AlignHCenter
            }
        }

    header: ToolBar {
        height: 60; background: null
        Button { text: "‹"; onClicked: mainStack.pop(); anchors.left: parent.left; anchors.margins: 10 }
    }

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 30; spacing: 20
        Rectangle {
            Layout.alignment: Qt.AlignHCenter; width: 100; height: 100; radius: 50; color: "#2B2930"
            Image { id: prev; anchors.fill: parent; source: currentProfile.avatar; fillMode: Image.PreserveAspectCrop }
            MouseArea { anchors.fill: parent; onClicked: customAvatarPicker.open() }
        }
        // ... внутри ColumnLayout ...

                TextField {
                    id: nf // Твой ID — nf
                    text: currentProfile.name
                    placeholderText: "Name"
                    Layout.fillWidth: true
                }

                TextField {
                    id: nif // Твой ID — nif
                    text: currentProfile.nick
                    placeholderText: "Nickname"
                    Layout.fillWidth: true
                }

                Button {
                    text: isNewProfile ? "CREATE" : "SAVE"
                    Layout.fillWidth: true; height: 50
                    onClicked: {
                        if (isNewProfile) {
                            var nid = Logic.createProfile(nf.text, nif.text, prev.source.toString());
                            // Сразу делаем его активным, чтобы не ждать перезагрузки
                            Logic.saveSetting("active_profile_id", nid);
                        } else {
                            Logic.updateProfile(currentProfile.id, nf.text, nif.text, prev.source.toString());
                        }
                        mainStack.pop(); // Возвращаемся в список
                    }
                }
    }
}
