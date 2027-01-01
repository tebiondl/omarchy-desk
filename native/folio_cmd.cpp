#include <QDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <QFile>
#include <QGenericPlugin>
#include <QGuiApplication>
#include <QKeyEvent>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QWindow>

class PathCommand final : public QObject {
    // The main window and a later split pane have separate QML contexts.
    static void enablePathClicks(QObject *owner) {
        if (!owner || owner->property("_deskPathClicks").toBool())
            return;
        auto *root = qmlContext(owner);
        auto *crumbs = root ? root->findObjectRecursively("crumbs") : nullptr;
        auto *context = crumbs ? qmlContext(crumbs) : nullptr;
        if (!context || !context->objectForName("bar") || !context->objectForName("pathField"))
            return;

        // Stay behind the links and inside the scrolling path, away from navigation
        // buttons. Folio hides this parent while searching or editing.
        QQmlComponent component(context->engine());
        component.setData(R"(
            import QtQuick
            MouseArea {
                parent: crumbs.parent
                anchors.fill: parent
                z: -1
                cursorShape: Qt.IBeamCursor
                onClicked: bar.editPath()
            }
        )", QUrl());
        if (auto *area = component.create(context)) {
            area->setParent(crumbs);
            owner->setProperty("_deskPathClicks", true);
        }
    }

public:
    QJsonObject settings;
    PathCommand() {
        QFile prefs(QDir::homePath() + "/.local/share/omarchy-desk/apps/folio/settings.json");
        if (prefs.open(QIODevice::ReadOnly))
            settings = QJsonDocument::fromJson(prefs.readAll()).object();
        connect(qGuiApp, &QGuiApplication::focusObjectChanged, this, [this](QObject *field) {
            if (auto *window = qGuiApp->focusWindow(); settings.value("blankClick").toBool(true) && window && window->property("activePane").isValid()) {
                enablePathClicks(window);
                enablePathClicks(window->property("rightPane").value<QObject *>());
            }
            auto *context = field ? qmlContext(field) : nullptr;
            if (settings.value("terminal").toBool(true) && context && context->objectForName("pathField") == field)
                field->installEventFilter(this);
        });
    }

    bool eventFilter(QObject *field, QEvent *event) override {
        if (event->type() != QEvent::KeyPress)
            return false;
        auto *key = static_cast<QKeyEvent *>(event);
        if ((key->key() != Qt::Key_Return && key->key() != Qt::Key_Enter) ||
            (key->modifiers() & ~Qt::KeypadModifier) || key->isAutoRepeat() ||
            field->property("text").toString().compare(settings.value("keyword").toString("terminal"), Qt::CaseInsensitive) != 0)
            return false;

        // Resolve Folio's own action and folder in this pane, including in split view.
        auto *context = qmlContext(field);
        auto *bar = context ? context->objectForName("bar") : nullptr;
        if (!bar || !bar->property("editing").toBool())
            return false;
        auto *backend = context->contextProperty("backend").value<QObject *>();
        auto *ops = context->contextProperty("fileOps").value<QObject *>();
        auto *folder = backend ? backend->property("folder").value<QObject *>() : nullptr;
        const QString path = folder ? folder->property("path").toString() : QString();
        if (!ops || !path.startsWith('/') || !QDir(path).exists() ||
            !QMetaObject::invokeMethod(ops, "openTerminal", Q_ARG(QString, path)))
            return false;
        QMetaObject::invokeMethod(bar, "stopEditing");
        event->accept();
        return true;
    }
};

class FolioCommandPlugin final : public QGenericPlugin {
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QGenericPluginFactoryInterface_iid FILE "folio_cmd.json")
public:
    QObject *create(const QString &, const QString &) override {
        // Avoid passing the launcher's extra plugin directory to terminals and other apps.
        const auto paths = qgetenv("QT_PLUGIN_PATH");
        const auto prefix = QFile::encodeName(QDir::homePath() + "/.local/share/omarchy-desk/apps/folio");
        if (paths == prefix)
            qunsetenv("QT_PLUGIN_PATH");
        else if (paths.startsWith(prefix + ':'))
            qputenv("QT_PLUGIN_PATH", paths.mid(prefix.size() + 1));
        return new PathCommand;
    }
};

#include "folio_cmd.moc"
