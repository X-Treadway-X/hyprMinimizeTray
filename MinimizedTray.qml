import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.Common
import qs.Modules.Plugins
import qs.Services
import qs.Widgets

// Bar widget: minimized windows as dimmed icons in the DankBar. Click = restore.
// Hidden while nothing is minimized. Works on every bar/monitor.
PluginComponent {
    id: root

    property var minimized: []
    readonly property real iconPx: Theme.barIconSize(root.barThickness)

    function refresh() {
        const toplevels = Hyprland.toplevels;
        const list = (toplevels && toplevels.values) || [];
        root.minimized = list.filter((t) => {
            return t.workspace && t.workspace.name === "special:minimized";
        }).map((t) => {
            return ({
                "address": t.address,
                "appId": (t.wayland && t.wayland.appId) || (t.lastIpcObject && t.lastIpcObject.class) || "unknown",
                "title": t.title || ""
            });
        });
    }

    function restore(address) {
        const pluginPath = pluginService.getPluginPath("hyprMinimizeTray");
        if (!pluginPath) {
            console.error("Hypr Minimize Tray: Could not find plugin directory.");
            return ;
        }
        // Hyprland may provide a bare hexadecimal address.
        // The restore script expects the address to start with 0x.
        const rawAddress = String(address);
        const normalizedAddress = rawAddress.startsWith("0x") ? rawAddress : "0x" + rawAddress;
        Quickshell.execDetached(["bash", pluginPath + "/scripts/hypr-unminimize.sh", normalizedAddress]);
    }

    Component.onCompleted: refresh()

    Connections {
        function onRawEvent(event) {
            switch (event.name) {
            case "openwindow":
            case "closewindow":
            case "movewindow":
            case "movewindowv2":
            case "windowtitle":
            case "windowtitlev2":
                refreshDelay.restart();
                break;
            }
        }

        target: Hyprland
    }

    Timer {
        id: refreshDelay

        interval: 100
        onTriggered: root.refresh()
    }

    Component {
        id: trayIcon

        Item {
            id: cell

            required property var modelData
            readonly property var entry: DesktopEntries.heuristicLookup(Paths.moddedAppId(modelData.appId))

            width: root.iconPx + Theme.spacingXS * 2
            height: root.iconPx + Theme.spacingXS * 2

            Rectangle {
                anchors.fill: parent
                radius: Theme.cornerRadiusS
                color: Theme.withAlpha(Theme.primary, area.containsMouse ? 0.15 : 0)
            }

            IconImage {
                id: iconImg

                anchors.centerIn: parent
                implicitSize: root.iconPx
                source: Paths.getAppIcon(cell.modelData.appId, cell.entry)
                mipmap: true
                smooth: true
                asynchronous: true
                visible: status === Image.Ready
                opacity: area.containsMouse ? 0.8 : 0.4
            }

            Rectangle {
                anchors.centerIn: parent
                width: root.iconPx
                height: root.iconPx
                visible: iconImg.status !== Image.Ready
                opacity: 0.5
                color: Theme.surfaceLight
                radius: Theme.cornerRadius

                StyledText {
                    anchors.centerIn: parent
                    text: (cell.modelData.appId || "?").charAt(0).toUpperCase()
                    font.pixelSize: Math.max(8, parent.width * 0.35)
                    color: Theme.primary
                }

            }

            MouseArea {
                id: area

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.restore(cell.modelData.address)
            }

        }

    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXXS
            visible: root.minimized.length > 0

            Repeater {
                model: root.minimized
                delegate: trayIcon
            }

        }

    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXXS
            visible: root.minimized.length > 0

            Repeater {
                model: root.minimized
                delegate: trayIcon
            }

        }

    }

}
