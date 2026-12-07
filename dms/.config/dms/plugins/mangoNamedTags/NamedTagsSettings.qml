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
}
