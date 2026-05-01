import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import "GameLogic.js" as Logic

Page {
    id: profilesListPage
    background: Rectangle { color: "#300a24" }

    // Наша динамическая модель
    ListModel { id: profilesListModel }

    function refreshProfiles() {
        profilesListModel.clear();
        var p = Logic.getAllProfiles();
        for (var i = 0; i < p.length; i++) {
            profilesListModel.append(p[i]);
        }
    }

    // Обновляем при входе на страницу
    StackView.onStatusChanged: {
        if (StackView.status === StackView.Activating) {
            refreshProfiles();
        }
    }

    Component.onCompleted: refreshProfiles()

    header: ToolBar {
        height: 60
        background: Rectangle { color: "#1A1A1A" }
        RowLayout {
            anchors.fill: parent; anchors.margins: 10
            Button {
                id: backBtn
                text: "‹"; width: 40; height: 40
                onClicked: mainStack.pop()
                contentItem: Text { text: "‹"; color: "white"; font.pixelSize: 30; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { color: backBtn.down ? "#3d3b42" : "#2B2930"; radius: 20 }
            }
            Label { text: qsTr("Select Profile"); color: "white"; font.pixelSize: 20; Layout.fillWidth: true }
            Button {
                id: addBtn
                width: 40; height: 40
                onClicked: mainStack.push("ProfilesPage.qml", { "isNewProfile": true })
                contentItem: Text { text: "+"; color: "white"; font.pixelSize: 24; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { color: addBtn.down ? "#ba431a" : "#E95420"; radius: 20 }
            }
        }
    }

    ListView {
        id: profView
        anchors.fill: parent; anchors.margins: 15; spacing: 10
        model: profilesListModel // Используем ID нашей ListModel

        // Пофиксил анимацию (убрал ошибку profilesList is not defined)
        add: Transition {
            NumberAnimation { properties: "opacity,scale"; from: 0; to: 1; duration: 400; easing.type: Easing.OutBack }
            NumberAnimation { properties: "y"; from: profView.height; duration: 400 }
        }

        delegate: Rectangle {
            id: profileDelegate
            width: profView.width; height: 80; color: "#1A1A1A"; radius: 12

            RowLayout {
                anchors.fill: parent; anchors.margins: 15; spacing: 15
                Rectangle {
                    width: 50; height: 50; radius: 25; color: "#2B2930"; clip: true
                    Image {
                        anchors.fill: parent
                        // ЗАМЕНА: вместо modelData.avatar пишем просто avatar
                        source: (typeof avatar !== "undefined" && avatar !== "default.png") ? avatar : ""
                        fillMode: Image.PreserveAspectCrop
                        visible: status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent;
                        // ЗАМЕНА: вместо modelData.name[0] пишем name[0]
                        text: (typeof name !== "undefined") ? name[0] : "?"
                        color: "#E95420";
                        visible: !parent.children[0].visible
                    }
                }
                Column {
                    Layout.fillWidth: true
                    // ЗАМЕНА: просто name и nick
                    Label { text: typeof name !== "undefined" ? name : qsTr("Unknown"); color: "white"; font.bold: true }
                    Label { text: typeof nick !== "undefined" ? "« " + nick + " »" : ""; color: "#E95420"; font.pixelSize: 12 }
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    // ЗАМЕНА: просто id
                    Logic.saveSetting("active_profile_id", id);
                    if (rootWindow.updateGameStats) rootWindow.updateGameStats();
                    mainStack.pop();
                }
            }
        }
    }
}
