import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins

// Bar widget: minimized windows as dimmed icons in the DankBar. Click = restore.
// Hidden while nothing is minimized. Works on every bar/monitor.
PluginComponent {
    id: root

    property var minimized: []
    readonly property real iconPx: Math.max(20, Math.round((root.widgetThickness > 0 ? root.widgetThickness : 40) * 0.7))
    readonly property string procId: "hyprMinimizeTray.clients." + Math.floor(Math.random() * 1e9)

    function refresh() {
        Proc.runCommand(root.procId, ["hyprctl", "clients", "-j"], (stdout, exitCode) => {
            if (exitCode !== 0)
                return;
            let list = [];
            try {
                list = JSON.parse(stdout);
            } catch (e) {
                return;
            }
            root.minimized = list.filter(c => c.workspace && c.workspace.name === "special:minimized").map(c => ({
                        address: c.address,
                        appId: c.class || c.initialClass || "unknown",
                        title: c.title || ""
                    }));
        }, 60, undefined, root);
    }

    function restore(address) {
        Quickshell.execDetached(["sh", "-c", "exec \"$HOME/.local/bin/hypr-unminimize.sh\" \"$1\"", "sh", address]);
    }

    Component.onCompleted: refresh()

    Connections {
        target: Hyprland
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
    }

    Timer {
        id: refreshDelay
        interval: 100
        onTriggered: root.refresh()
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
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
