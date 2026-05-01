QT += qml quick sql quickcontrols2 gui core
CONFIG += c++11

SOURCES += main.cpp
# RESOURCES += qml.qrc  <-- УДАЛИ ЭТО НАФИГ!

assets.path = /assets
assets.files = assets/*.svg

icon.path = /assets
icon.file = assets/HASH_Icon.svg

splash.path = /assets
splash.files = assets/HASH_Splash.svg

# Теперь настраиваем установку файлов
qml_files.path = /
qml_files.files = *.qml

js_files.path = /
js_files.files = *.js

sounds.path = /Sounds
sounds.files = Sounds/*.wav

# Обои тоже копируем как файлы
backgrounds.path = /"Imatges de Background"
backgrounds.files = "Imatges de Background"/*

# Системные файлы для Clickable
target.path = /

url_dispatcher.path = /
url_dispatcher.files = Hashy_URL_Node.url-dispatcher

content_hub.path = /
content_hub.files = Hash_contentHub.json

manifest.path = /
manifest.files = manifest.json

apparmor.path = /
apparmor.files = hash.apparmor

desktop_entry.path = /
desktop_entry.files = hash.desktop

avatar_in_game.path = /
avatar_in_game.files = default.png

# Всё это пойдет в пакет .click как есть
INSTALLS += target manifest apparmor desktop_entry qml_files js_files sounds backgrounds url_dispatcher content_hub assets avatar_in_game
