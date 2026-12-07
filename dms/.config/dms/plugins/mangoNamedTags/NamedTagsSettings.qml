import QtQuick
import qs.Modules.Plugins
import qs.Widgets
import "TagModel.js" as TagModel

PluginSettings {
    pluginId: "mangoNamedTags"

    StringSetting {
        settingKey: "labels"
        label: "Tag labels"
        description: "Comma-separated labels starting at tag 1. Empty entries use numbers; an entirely blank field uses numbers for all tags. Unicode glyphs work if your bar font supports them."
        defaultValue: TagModel.defaultLabels
        placeholder: "TERM, WEB, CODE, MAIL"
    }

    ToggleSetting {
        settingKey: "hideEmpty"
        label: "Hide empty tags"
        description: "Keep only active, occupied and urgent tags visible."
        defaultValue: false
    }

    ToggleSetting {
        settingKey: "showAll"
        label: "Show all available tags"
        description: "Include unnamed empty tags as numbers. Has no effect when Hide empty tags is enabled."
        defaultValue: false
    }

    ToggleSetting {
        settingKey: "followFocused"
        label: "Follow focused monitor"
        description: "Display tags of the focused monitor instead of the monitor hosting this widget."
        defaultValue: false
    }

    SelectionSetting {
        settingKey: "activeStyle"
        label: "Active tag style"
        description: "Solid uses the primary color as the active tag background."
        defaultValue: "solid"
        options: [
            { label: "Solid", value: "solid" },
            { label: "Outline", value: "outline" },
            { label: "Underline", value: "underline" },
            { label: "Text only", value: "text" }
        ]
    }

    SliderSetting {
        settingKey: "tagRadius"
        label: "Corner radius"
        defaultValue: 6
        minimum: 0
        maximum: 16
        unit: "px"
    }

    SliderSetting {
        settingKey: "tagSpacing"
        label: "Spacing between tags"
        defaultValue: 3
        minimum: 0
        maximum: 12
        unit: "px"
    }

    SliderSetting {
        settingKey: "tagPadding"
        label: "Horizontal padding"
        defaultValue: 7
        minimum: 0
        maximum: 20
        unit: "px"
    }

    SliderSetting {
        settingKey: "tagBorderWidth"
        label: "Border width"
        defaultValue: 1
        minimum: 0
        maximum: 3
        unit: "px"
    }

    SliderSetting {
        settingKey: "emptyOpacity"
        label: "Empty tag text opacity"
        defaultValue: 100
        minimum: 10
        maximum: 100
        unit: "%"
    }

    StringSetting {
        settingKey: "tagFontFamily"
        label: "Font family"
        description: "Leave blank to inherit the DMS font."
        defaultValue: ""
        placeholder: "e.g. Departure Mono"
    }

    SliderSetting {
        settingKey: "tagFontSize"
        label: "Font size (0 = DMS default)"
        defaultValue: 0
        minimum: 0
        maximum: 24
        unit: "px"
    }

    StringSetting {
        settingKey: "tagPrimary"
        label: "Primary color override"
        description: "Optional #RRGGBB. Leave blank for the live DMS theme."
        defaultValue: ""
        placeholder: "#64eafa"
    }

    StringSetting {
        settingKey: "tagSurface"
        label: "Surface color override"
        description: "Optional #RRGGBB. Leave blank for the live DMS theme."
        defaultValue: ""
        placeholder: "#161f20"
    }

    StringSetting {
        settingKey: "tagSecondary"
        label: "Secondary color override"
        description: "Optional #RRGGBB. Leave blank for the live DMS theme."
        defaultValue: ""
        placeholder: "#8c999b"
    }
}
