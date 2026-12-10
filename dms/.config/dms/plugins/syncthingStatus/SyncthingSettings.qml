import QtQuick
import qs.Modules.Plugins

PluginSettings {
    pluginId: "syncthingStatus"

    ToggleSetting {
        settingKey: "showLabel"
        label: "Show status text"
        description: "Show a short status beside the Syncthing icon on horizontal bars."
        defaultValue: false
    }
    SliderSetting {
        settingKey: "pollSeconds"
        label: "Refresh interval"
        description: "Folder status queries can be expensive on large libraries."
        defaultValue: 30
        minimum: 10
        maximum: 120
        unit: "s"
    }
    StringSetting {
        settingKey: "configPath"
        label: "Syncthing configuration file"
        description: "Leave blank to find config.xml in the standard state or config directory. The API key is read locally and never saved in plugin settings."
        defaultValue: ""
        placeholder: "~/.local/state/syncthing/config.xml"
    }
}
