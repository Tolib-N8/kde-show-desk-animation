cmake_minimum_required(VERSION 3.16)
project(kde-show-desk-animation-containment LANGUAGES CXX)

set(KF6_MIN_VERSION "6.0.0")
set(QT_MIN_VERSION "6.5.0")

find_package(ECM ${KF6_MIN_VERSION} REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)

find_package(Qt6 ${QT_MIN_VERSION} REQUIRED COMPONENTS Core DBus Widgets)
find_package(KF6 ${KF6_MIN_VERSION} REQUIRED COMPONENTS CoreAddons I18n Config)
find_package(Plasma REQUIRED)

kcoreaddons_add_plugin(kde-show-desk-animation
    SOURCES showdesktopaction.cpp
    INSTALL_NAMESPACE "plasma/containmentactions"
)

target_link_libraries(kde-show-desk-animation
    Qt6::Core
    Qt6::DBus
    Qt6::Widgets
    KF6::CoreAddons
    KF6::I18n
    Plasma::Plasma
)
