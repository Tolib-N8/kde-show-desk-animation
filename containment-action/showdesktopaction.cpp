#include "showdesktopaction.h"

#include <QDBusInterface>
#include <QDBusReply>

#include <KLocalizedString>
#include <KPluginFactory>

ShowDesktopAction::ShowDesktopAction(QObject *parent, const QVariantList &args)
    : Plasma::ContainmentActions(parent, args)
    , m_action(new QAction(this))
{
    m_action->setText(i18n("Toggle Show Desktop"));
    connect(m_action, &QAction::triggered, this, &ShowDesktopAction::toggleShowDesktop);
}

QList<QAction *> ShowDesktopAction::contextualActions()
{
    return {m_action};
}

void ShowDesktopAction::toggleShowDesktop()
{
    QDBusInterface iface(QStringLiteral("org.kde.KWin"),
                         QStringLiteral("/KWin"),
                         QStringLiteral("org.kde.KWin"));
    if (!iface.isValid()) {
        return;
    }
    const bool current = iface.property("showingDesktop").toBool();
    iface.call(QStringLiteral("showDesktop"), !current);
}

K_PLUGIN_CLASS_WITH_JSON(ShowDesktopAction, "metadata.json")

#include "showdesktopaction.moc"
