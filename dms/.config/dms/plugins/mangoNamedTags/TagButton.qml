import QtQuick
import qs.Common
import qs.Widgets
import "TagStyle.js" as TagStyle

Rectangle {
    id: button
    property var tag: null
    property var appearance: TagStyle.normalize(null)
    property bool vertical: false
    property real thickness: 28
    property real labelSize: Theme.fontSizeSmall
    signal activated(bool toggle)

    readonly property color primaryColor: appearance.primaryOverride || Theme.primary
    readonly property color surfaceColor: appearance.surfaceOverride || Theme.surface || Theme.chipSurface
    readonly property color secondaryColor: appearance.secondaryOverride || Theme.secondary || Theme.surfaceVariantText
    readonly property color urgentColor: Theme.error || "#e38c70"
    readonly property real crossSize: Math.max(1, thickness - 4)
    readonly property bool tagActive: tag !== null && tag.active
    readonly property bool tagUrgent: tag !== null && tag.urgent
    readonly property var presentation: TagStyle.presentation(tag, appearance.activeStyle)

    function roleColor(role) {
        switch (role) {
        case "primary": return primaryColor;
        case "surface": return surfaceColor;
        case "error": return urgentColor;
        default: return secondaryColor;
        }
    }

    visible: tag !== null && tag.visible
    enabled: visible
    width: vertical ? crossSize : Math.max(crossSize, Math.min(180, label.implicitWidth + 2 * appearance.padding))
    height: crossSize
    radius: Math.min(appearance.radius, height / 2)
    color: roleColor(presentation.fill)
    border.width: presentation.outline ? Math.min(appearance.borderWidth, Math.floor(height / 2)) : 0
    border.color: roleColor(presentation.border)

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: button.roleColor(button.presentation.text)
        opacity: mouse.pressed ? 0.15 : mouse.containsMouse ? 0.08 : 0
    }

    Rectangle {
        visible: button.presentation.underline
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.min(2, parent.height / 4)
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(0, parent.width - 2 * Math.min(6, parent.width / 4))
        height: Math.min(parent.height / 4, Math.max(1, button.appearance.borderWidth))
        radius: height / 2
        color: button.tagUrgent ? button.urgentColor : button.primaryColor
    }

    Accessible.role: Accessible.Button
    Accessible.name: tag ? "Tag " + (tag.index + 1) + ": " + tag.label
        + (tagActive ? ", active" : "") + (tagUrgent ? ", urgent" : "") : ""
    Accessible.description: "Left click to select; right click to toggle"
    Accessible.onPressAction: button.activated(false)

    StyledText {
        id: label
        anchors.centerIn: parent
        width: Math.max(0, parent.width - (button.vertical ? 4 : 2 * button.appearance.padding))
        text: button.tag ? button.tag.label : ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Math.max(1, Math.min(button.appearance.fontSize || button.labelSize, button.height - 4))
        // Keep the same font weight for stable button widths on focus changes.
        font.weight: Font.Medium
        color: button.roleColor(button.presentation.text)
        opacity: button.presentation.empty ? button.appearance.emptyOpacity : 1
    }

    Binding {
        target: label
        property: "font.family"
        value: button.appearance.fontFamily
        when: button.appearance.fontFamily.length > 0
        restoreMode: Binding.RestoreBindingOrValue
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
