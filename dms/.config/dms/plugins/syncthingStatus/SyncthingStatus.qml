import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Modules.Plugins
import qs.DCommon.Widgets

PluginComponent {
    id: root
    layerNamespacePlugin: "syncthing-status"
    popoutWidth: 430
    popoutHeight: 470

    property var snapshot: ({state: "loading", label: "Checking", icon: "sync", folders: [], connected: 0, devices: 0, message: "Checking Syncthing…", url: ""})
    property real downloadRate: 0
    property real uploadRate: 0
    readonly property string configPath: pluginData.configPath || ""
    readonly property int pollSeconds: Math.max(10, Math.min(120, Number(pluginData.pollSeconds) || 30))
    readonly property bool showLabel: pluginData.showLabel === true
    readonly property color statusColor: snapshot.state === "error" ? Theme.error
        : snapshot.state === "offline" || snapshot.state === "disconnected" || snapshot.state === "paused" ? Theme.surfaceVariantText
        : Theme.primary
    readonly property string helperPath: decodeURIComponent(Qt.resolvedUrl("status.py").toString().replace(/^file:\/\//, ""))

    function unavailable(message) {
        snapshot = {state: "offline", label: "Offline", icon: "cloud_off", folders: [], connected: 0, devices: 0, message: message, url: snapshot.url || ""};
        downloadRate = uploadRate = 0;
    }
    function refresh() {
        if (!poller.running) {
            watchdog.restart();
            poller.running = true;
        }
    }
    function acceptSnapshot(value) {
        const elapsed = value.timestamp - (snapshot.timestamp || 0);
        downloadRate = elapsed > 0 && snapshot.timestamp ? Math.max(0, (value.inBytes - snapshot.inBytes) / elapsed) : 0;
        uploadRate = elapsed > 0 && snapshot.timestamp ? Math.max(0, (value.outBytes - snapshot.outBytes) / elapsed) : 0;
        snapshot = value;
    }
    function bytes(value) {
        if (!isFinite(value) || value <= 0) return "0 B";
        const units = ["B", "KiB", "MiB", "GiB", "TiB"];
        const i = Math.min(4, Math.floor(Math.log(value) / Math.log(1024)));
        return (value / Math.pow(1024, i)).toFixed(i ? 1 : 0) + " " + units[i];
    }
    function folderDetail(folder) {
        if (folder.message) return folder.message;
        if (folder.errors) return folder.errors + " sync error(s)";
        if (folder.state === "paused") return "Paused";
        const parts = [folder.state === "idle" ? "Idle" : folder.state];
        if (folder.needItems) parts.push(folder.needItems + " local items pending · " + bytes(folder.needBytes));
        if (folder.remoteItems) parts.push(folder.remoteItems + " peer items pending · " + bytes(folder.remoteBytes));
        return parts.join("\n");
    }

    Component.onCompleted: Qt.callLater(refresh)
    onConfigPathChanged: Qt.callLater(refresh)
    pillRightClickAction: () => root.refresh()

    Timer {
        interval: root.pollSeconds * 1000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }
    Timer {
        id: watchdog
        interval: 45000
        onTriggered: {
            poller.running = false;
            root.unavailable("Syncthing status timed out. Check the service and network.");
        }
    }
    Process {
        id: poller
        command: ["python3", root.helperPath, "--config", root.configPath]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const value = JSON.parse(text);
                    if (!value.state || !Array.isArray(value.folders)) throw new Error("Invalid status");
                    root.acceptSnapshot(value);
                } catch (error) {
                    root.unavailable("Could not read Syncthing status.");
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            watchdog.stop();
            if (exitCode !== 0) root.unavailable("Syncthing status helper failed. Check Python 3 and the configuration path.");
        }
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingS
            DIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: root.snapshot.icon
                size: root.iconSize
                color: root.statusColor
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.showLabel
                text: root.snapshot.label
                font.pixelSize: root.textSize
                color: root.statusColor
            }
        }
    }
    verticalBarPill: Component {
        DIcon {
            name: root.snapshot.icon
            size: root.iconSize
            color: root.statusColor
        }
    }
    popoutContent: Component {
        PopoutComponent {
            id: panel
            headerText: "Syncthing · " + root.snapshot.label
            detailsText: root.snapshot.connected + "/" + root.snapshot.devices + " devices connected"
                + (root.snapshot.pausedFolders ? " · " + root.snapshot.pausedFolders + " folders paused" : "")
            spacing: Theme.spacingS

            Row {
                spacing: Theme.spacingS
                DButton {
                    text: "Open web UI"
                    iconName: "open_in_new"
                    enabled: !!root.snapshot.url
                    onClicked: Qt.openUrlExternally(root.snapshot.url)
                }
                DButton {
                    text: poller.running ? "Checking…" : "Refresh"
                    iconName: "refresh"
                    variant: "outlined"
                    enabled: !poller.running
                    onClicked: root.refresh()
                }
            }
            StyledText {
                width: parent.width
                text: "↓ " + root.bytes(root.downloadRate) + "/s    ↑ " + root.bytes(root.uploadRate) + "/s"
                color: Theme.surfaceVariantText
                font.pixelSize: Theme.fontSizeSmall
            }
            StyledText {
                width: parent.width
                text: root.snapshot.message || ""
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                color: root.statusColor
                font.pixelSize: Theme.fontSizeSmall
            }
            ListView {
                width: parent.width
                height: 245
                clip: true
                spacing: Theme.spacingS
                model: root.snapshot.folders
                delegate: Column {
                    required property var modelData
                    width: ListView.view.width
                    spacing: 2
                    StyledText {
                        width: parent.width
                        text: modelData.name
                        textFormat: Text.PlainText
                        font.bold: true
                        elide: Text.ElideRight
                        color: modelData.errors ? Theme.error : Theme.surfaceText
                    }
                    StyledText {
                        width: parent.width
                        text: root.folderDetail(modelData)
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        color: Theme.surfaceVariantText
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }
            }
        }
    }
}
