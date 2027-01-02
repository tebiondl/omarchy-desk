#include <QDir>
#include <QGenericPlugin>
#include <QGuiApplication>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>
#include <QTimer>

// Drive a separate offscreen Folio. The test launcher substitutes xdg-terminal-exec.
class FolioTest : public QGenericPlugin {
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QGenericPluginFactoryInterface_iid FILE "test.json")
    static QQuickItem *visibleText(QQuickItem *item, const QString &text) {
        if (!item->isVisible())
            return nullptr;
        if (item->property("text").toString() == text)
            return item;
        for (auto *child : item->childItems())
            if (auto *found = visibleText(child, text))
                return found;
        return nullptr;
    }

    static bool folderMenu(QQuickWindow *window) {
        // In columns view the selected folder's contents are one column
        // to the right of the active directory. Create in the clicked one.
        window->resize(1150, 760);
        QTest::qWait(150);
        auto find = [window](const QString &text) { return visibleText(window->contentItem(), text); };
        auto center = [](QQuickItem *item) { return item->mapToScene(item->boundingRect().center()).toPoint(); };
        auto *folder = find("Carpeta");
        if (!folder)
            return false;
        QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, center(folder));
        QTest::qWait(200);
        auto *file = find("archivo.txt");
        if (!file)
            return false;
        auto pos = center(file);
        QTest::mouseClick(window, Qt::RightButton, Qt::NoModifier, pos + QPoint(0, 100));
        QTest::qWait(100);
        const QString label = "Crear documento de texto (.txt)";
        auto *entry = find(label);
        auto *newFolder = find("Nueva carpeta");
        if (!entry || !newFolder || center(entry).y() <= center(newFolder).y())
            return false;
        QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, center(entry));
        const QString doc = QDir::homePath() + "/Demo con espacios/Carpeta/Nuevo documento de texto.txt";
        if (!QTest::qWaitFor([&] { return QFileInfo::exists(doc); }, 2000))
            return false;
        QTest::qWait(150);
        file = find("archivo.txt");
        if (!file)
            return false;
        QTest::mouseClick(window, Qt::RightButton, Qt::NoModifier, center(file));
        QTest::qWait(100);
        bool hidden = find("Copiar ruta") && !find(label);
        QTest::keyClick(window, Qt::Key_Escape);
        QTest::qWait(100);
        return hidden;
    }
public:
    QObject *create(const QString &, const QString &) override {
        QTimer::singleShot(500, [] {
            auto *window = qobject_cast<QQuickWindow *>(qGuiApp->focusWindow());
            if (!window)
                return qGuiApp->exit(2);
            if (!folderMenu(window))
                return qGuiApp->exit(11);
            auto click = [window](QQuickItem *item, QPointF pos) {
                QTest::mouseClick(window, Qt::LeftButton, Qt::NoModifier, item->mapToScene(pos).toPoint());
                QTest::qWait(100);
            };
            auto breadcrumbs = [](QObject *owner) {
                auto *ctx = owner ? qmlContext(owner) : nullptr;
                return ctx ? qobject_cast<QQuickItem *>(ctx->findObjectRecursively("crumbs")) : nullptr;
            };
            auto clickBlank = [&](QObject *owner) {
                auto *row = breadcrumbs(owner);
                if (!row)
                    return false;
                auto *content = row->parentItem();
                click(content, {content->width() - 10, content->height() / 2});
                auto *input = qmlContext(row)->objectForName("pathField");
                return input && input == window->activeFocusItem() &&
                       input->property("text").toString().contains("Demo") &&
                       input->property("selectedText") == input->property("text");
            };
            if (!clickBlank(window))
                return qGuiApp->exit(5);
            QTest::keyClick(window, Qt::Key_Escape);
            QTest::qWait(100);
            // Go up via the home breadcrumb, then back using the actual arrow.
            QQuickItem *home = nullptr;
            for (auto *item : breadcrumbs(window)->childItems()) {
                if (item->property("index").toInt() == 0 && item->property("last").isValid())
                    home = qobject_cast<QQuickItem *>(qmlContext(item)->objectForName("crumbMouse"));
            }
            if (!home)
                return qGuiApp->exit(6);
            click(home, home->boundingRect().center());
            auto *pane = window->property("activePane").value<QObject *>();
            if (!pane || pane->property("editingPath").toBool() ||
                pane->property("loadedPath").toString() != QDir::homePath())
                return qGuiApp->exit(7);
            auto *back = window->findChild<QQuickItem *>("backButton");
            if (!back)
                return qGuiApp->exit(8);
            click(back, back->boundingRect().center());
            if (pane->property("editingPath").toBool() || !pane->property("loadedPath").toString().contains("Demo"))
                return qGuiApp->exit(9);
            QTest::keyClick(window, Qt::Key_N, Qt::ControlModifier | Qt::AltModifier);
            QTest::qWait(150);
            if (!clickBlank(window->property("rightPane").value<QObject *>()))
                return qGuiApp->exit(10);
            QTest::keyClick(window, Qt::Key_Escape);
            QTest::keyClick(window, Qt::Key_W, Qt::ControlModifier);
            QTest::qWait(150);
            auto typeTerminal = [window] {
                for (auto k : {Qt::Key_T, Qt::Key_E, Qt::Key_R, Qt::Key_M, Qt::Key_I,
                               Qt::Key_N, Qt::Key_A, Qt::Key_L, Qt::Key_Return})
                    QTest::keyClick(window, k);
                QTest::qWait(150);
            };
            // Typing in the search field must not launch anything.
            QTest::keyClick(window, Qt::Key_Slash);
            typeTerminal();
            QTest::keyClick(window, Qt::Key_Escape);
            QTest::keyClick(window, Qt::Key_L, Qt::ControlModifier);
            auto *field = window->activeFocusItem();
            if (!field || !field->property("text").toString().contains("Demo"))
                return qGuiApp->exit(3);
            typeTerminal();
            if (field == window->activeFocusItem())
                return qGuiApp->exit(4);
            // An ordinary path still navigates, even to a directory named terminal.
            QTest::keyClick(window, Qt::Key_L, Qt::ControlModifier);
            field->setProperty("text", QDir::homePath() + "/terminal");
            QTest::keyClick(window, Qt::Key_Return);
            QTest::qWait(200);
            QTest::keyClick(window, Qt::Key_L, Qt::ControlModifier);
            typeTerminal();
            // The old keyword must no longer open a terminal.
            QTest::keyClick(window, Qt::Key_L, Qt::ControlModifier);
            for (auto k : {Qt::Key_C, Qt::Key_M, Qt::Key_D, Qt::Key_Return})
                QTest::keyClick(window, k);
            QTest::qWait(200);
            qGuiApp->quit();
        });
        return new QObject;
    }
};

#include "folio_cmd.moc"
