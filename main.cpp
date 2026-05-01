#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QDir>
#include <QStandardPaths>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char *argv[])
{
    QCoreApplication::setAttribute(Qt::AA_EnableHighDpiScaling);

    QGuiApplication app(argc, argv);
    app.setApplicationName("hash.jasonwalt-baba");

    // 1. Сначала создаем объект движка
    QQmlApplicationEngine engine;

    // 2. Теперь настраиваем пути для базы данных
    QString dataPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/QML/OfflineStorage/Databases";
    QDir dir;
    if (!dir.exists(dataPath)) {
        dir.mkpath(dataPath);
    }
    engine.setOfflineStoragePath(QStandardPaths::writableLocation(QStandardPaths::AppDataLocation));

    // 3. Определяем пути к файлам
    QString appPath = QCoreApplication::applicationDirPath();
    engine.rootContext()->setContextProperty("appPath", appPath);

    const QUrl url = QUrl::fromLocalFile(appPath + "/main.qml");

    // 4. Подключаем проверку загрузки
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);

    // 5. И только в самом конце загружаем файл
    engine.load(url);

    return app.exec();
}
