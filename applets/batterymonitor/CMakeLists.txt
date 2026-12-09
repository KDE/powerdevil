plasma_add_applet(org.kde.plasma.battery
    QML_SOURCES
        BatteryItem.qml
        CompactRepresentation.qml
        InhibitionHint.qml
        InhibitionItem.qml
        main.qml
        PopupDialog.qml
        PowerProfileItem.qml
    CPP_SOURCES
        powerprofilescontrol.cpp
        powerprofilescontrol.h
        applicationdata_p.cpp
        applicationdata_p.h
    RESOURCES
        main.xml
    GENERATE_APPLET_CLASS
)

ecm_qt_declare_logging_category(org.kde.plasma.battery
        HEADER "batterymonitor_debug.h"
        IDENTIFIER "APPLETS::BATTERYMONITOR"
        CATEGORY_NAME org.kde.applets.batterymonitor
        DESCRIPTION "Battery Monitor applet" EXPORT "APPLETS::BATTERYMONITOR"
)

target_link_libraries(org.kde.plasma.battery PRIVATE Qt::DBus KF6::Service)

ecm_qt_install_logging_categories(
        EXPORT APPLETS::BATTERYMONITOR
        FILE applets/batterymonitor.categories
        DESTINATION ${KDE_INSTALL_LOGGINGCATEGORIESDIR}
)
