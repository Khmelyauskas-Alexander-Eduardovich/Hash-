QT += qml quick svg sql network gui core
CONFIG += c++11
SOURCES += main.cpp

target.path = /
INSTALLS += target

# Копируем QML и JS (путь /qml внутри пакета)
qml_files.path = /qml
qml_files.files = $$PWD/qml/main.qml $$PWD/qml/GameLogic.js
INSTALLS += qml_files

# Копируем системные файлы для Ubuntu Touch (уже без .in)
desktop.path = /
desktop.files = $$PWD/hash.desktop

manifest.path = /
manifest.files = $$PWD/manifest.json

apparmor.path = /
apparmor.files = $$PWD/hash.apparmor

INSTALLS += desktop manifest apparmor

RESOURCES += qml/qml.qrc \
             assets/assets.qrc

# Копируем иконку и сплэш
assets_files.path = /assets
assets_files.files = $$PWD/assets/*
INSTALLS += assets_files
