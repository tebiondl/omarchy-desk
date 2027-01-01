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
public:
    QObject *create(const QString &, const QString &) override {
        QTimer::singleShot(500, [] {
            auto *window = qobject_cast<QQuickWindow *>(qGuiApp->focusWindow());
            if (!window)
                return qGuiApp->exit(2);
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
