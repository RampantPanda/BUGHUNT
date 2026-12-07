import QtQuick
import qs.Common
import qs.Widgets

Rectangle {
    id: button
    property var tag: null
    property bool vertical: false
    property real thickness: 28
    property real labelSize: Theme.fontSizeSmall
    signal activated(bool toggle)

    readonly property color accent: Theme.primary
    readonly property color normalText: Theme.widgetTextColor || Theme.surfaceText
    readonly property color urgentColor: Theme.error || "#e38c70"
    readonly property real crossSize: Math.max(1, thickness - 4)
    readonly property bool tagActive: tag !== null && tag.active
    readonly property bool tagUrgent: tag !== null && tag.urgent
    readonly property bool tagOccupied: tag !== null && tag.occupied

    visible: tag !== null && tag.visible
    enabled: visible
    width: vertical ? crossSize : Math.max(crossSize, Math.min(180, label.implicitWidth + 14))
    height: crossSize
    radius: Math.min(6, height / 3)
    color: mouse.pressed || mouse.containsMouse || tagActive
        ? Qt.rgba(accent.r, accent.g, accent.b, mouse.pressed ? 0.24 : 0.12)
        : "transparent"
    border.width: tagActive || tagUrgent ? 1 : 0
    border.color: tagUrgent ? urgentColor : accent

    Accessible.role: Accessible.Button
    Accessible.name: tag ? "Tag " + (tag.index + 1) + ": " + tag.label
        + (tagActive ? ", active" : "") + (tagUrgent ? ", urgent" : "") : ""
    Accessible.description: "Left click to select; right click to toggle"
    Accessible.onPressAction: button.activated(false)

    StyledText {
        id: label
        anchors.centerIn: parent
        width: Math.max(0, parent.width - (button.vertical ? 4 : 12))
        text: button.tag ? button.tag.label : ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Math.max(1, Math.min(button.labelSize, button.height - 4))
        // Keep the same font weight for stable button widths on focus changes.
        font.weight: Font.Medium
        color: button.tagUrgent ? button.urgentColor : button.tagActive ? button.accent : button.normalText
        opacity: button.tagActive || button.tagOccupied || button.tagUrgent ? 1 : mouse.containsMouse ? 0.85 : 0.5
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => button.activated(event.button === Qt.RightButton)
    }
}
