import QtQuick
import qs.Common
import qs.Widgets
import "TagStyle.js" as TagStyle

Grid {
    id: strip
    property var appearance: TagStyle.normalize(null)
    property bool vertical: false
    property var stateModel: ({ records: {}, slotCount: 0, visibleCount: 0 })
    property real thickness: 28
    property real labelSize: Theme.fontSizeSmall
    property string statusText: "Mango…"
    signal activated(int tagIndex, bool toggle)

    columns: vertical ? 1 : Math.max(1, stateModel.slotCount)
    spacing: appearance.spacing

    // The number of slots changes only when the output's tag inventory
    // changes. Occupancy and focus update existing delegates in place.
    Repeater {
        model: strip.stateModel.slotCount
        delegate: TagButton {
            required property int index
            tag: strip.stateModel.records[index] || null
            appearance: strip.appearance
            vertical: strip.vertical
            thickness: strip.thickness
            labelSize: strip.labelSize
            onActivated: toggle => strip.activated(index, toggle)
        }
    }

    StyledText {
        visible: strip.stateModel.visibleCount === 0
        text: strip.statusText
        width: strip.vertical ? Math.max(1, strip.thickness - 4) : implicitWidth
        height: Math.max(1, strip.thickness - 4)
        textFormat: Text.PlainText
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        color: Theme.surfaceVariantText
        font.pixelSize: strip.labelSize
    }
}
