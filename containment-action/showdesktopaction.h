#pragma once

#include <QAction>
#include <QList>
#include <QVariantList>

#include <Plasma/ContainmentActions>

class ShowDesktopAction : public Plasma::ContainmentActions
{
    Q_OBJECT
public:
    explicit ShowDesktopAction(QObject *parent, const QVariantList &args);

    QList<QAction *> contextualActions() override;

private Q_SLOTS:
    void toggleShowDesktop();

private:
    QAction *m_action;
};
