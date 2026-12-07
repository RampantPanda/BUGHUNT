import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Modules.Plugins
import "TagModel.js" as TagModel
import "TagStyle.js" as TagStyle

PluginComponent {
    id: root

    readonly property var appearance: TagStyle.normalize(pluginData)
    readonly property var labels: TagModel.parseLabels(pluginData ? pluginData.labels : undefined)
    readonly property bool hideEmpty: !!(pluginData && pluginData.hideEmpty === true)
    readonly property bool showAll: !!(pluginData && pluginData.showAll === true)
    readonly property bool followFocused: !!(pluginData && pluginData.followFocused === true)
    readonly property string outputName: TagModel.selectOutput(
        parentScreen ? parentScreen.name : "", MangoService.activeOutput, followFocused)
    readonly property var outputState: MangoService.outputs ? MangoService.outputs[outputName] : null
    readonly property var tagState: TagModel.build(outputState, labels, hideEmpty, showAll)
    readonly property string statusLabel: !MangoService.available ? "Mango offline"
        : !outputState || tagState.slotCount === 0 ? "Mango…"
        : "No visible tags"

    function activateTag(index, toggle) {
        const request = TagModel.action(tagState, index, toggle, outputName, MangoService.activeOutput);
        if (!request)
            return;
        if (request.type === "cross") {
            Quickshell.execDetached(request.command);
        } else if (request.type === "toggle") {
            MangoService.toggleTag(request.output, request.index);
        } else {
            MangoService.switchToTag(request.output, request.index);
        }
    }

    horizontalBarPill: Component {
        TagStrip {
            vertical: false
            stateModel: root.tagState
            appearance: root.appearance
            thickness: root.widgetThickness
            labelSize: root.textSize > 0 ? root.textSize : Theme.fontSizeSmall
            statusText: root.statusLabel
            onActivated: (index, toggle) => root.activateTag(index, toggle)
        }
    }

    verticalBarPill: Component {
        TagStrip {
            vertical: true
            stateModel: root.tagState
            appearance: root.appearance
            thickness: root.widgetThickness
            labelSize: root.textSize > 0 ? root.textSize : Theme.fontSizeSmall
            statusText: root.statusLabel
            onActivated: (index, toggle) => root.activateTag(index, toggle)
        }
    }
}
