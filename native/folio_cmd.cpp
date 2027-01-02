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
    // Folio only asks plugins for actions on selected items. Reuse the same
    // action on empty space, with the clicked column's folder as its target.
    static void enableNewText(QObject *owner) {
        auto *root = owner ? qmlContext(owner) : nullptr;
        auto *loader = root ? root->findObjectRecursively("fileMenuLoader") : nullptr;
        if (!loader || !qmlContext(loader) || loader->property("_deskNewText").toBool())
            return;
        auto *context = qmlContext(loader);
        QQmlComponent component(context->engine());
        component.setData(R"qml(
            import QtQuick
            Connections {
                target: fileMenuLoader
                function attach() {
                    const popup = fileMenuLoader.item
                    for (let i = 0; i < popup.count; ++i) {
                        if (popup.itemAt(i)?.keys !== "Ctrl+Shift+N")
                            continue
                        const type = Qt.createComponent("qrc:/FolioUI/FolioMenuItem.qml")
                        if (type.status !== Component.Ready)
                            return
                        const entry = type.createObject(popup, {shown: false})
                        if (!entry)
                            return
                        popup.insertItem(i + 1, entry)
                        popup.aboutToShow.connect(function() {
                            const blank = !popup.forItem && !popup.trashView && popup.folder.startsWith("/")
                            const action = blank && plugins.actionsFor([popup.folder]).find(
                                a => a.plugin === "desk-new-text" && a.id === "new-text")
                            entry.text = action ? action.label : ""
                            entry.shown = !!action
                        })
                        entry.triggered.connect(function() {
                            if (entry.shown)
                                backend.perform("desk-new-text", "new-text", [popup.folder])
                        })
                        return
                    }
                }
                function onLoaded() { attach() }
                Component.onCompleted: if (fileMenuLoader.item) attach()
            }
        )qml", QUrl());
        if (auto *connection = component.create(context)) {
            connection->setParent(loader);
            loader->setProperty("_deskNewText", true);
        }
    }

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
            if (auto *window = qGuiApp->focusWindow(); window && window->property("activePane").isValid()) {
                auto *right = window->property("rightPane").value<QObject *>();
                if (settings.value("blankClick").toBool(true)) {
                    enablePathClicks(window);
                    enablePathClicks(right);
                }
                if (settings.value("newText").toBool()) {
                    enableNewText(window);
                    enableNewText(right);
                }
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
