pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string status: "Checking status…"
    property string error: ""
    readonly property bool busy: action.running
    property bool refreshPending: false
    // Omdrop's installer places its entry point in the user's bin directory.
    readonly property var environment: ({ PATH: Quickshell.env("PATH") + ":" + Quickshell.env("HOME") + "/.local/bin" })

    function refresh() {
        if (action.running) return
        if (reader.running) {
            refreshPending = true
            return
        }
        refreshPending = false
        reader.running = true
    }

    function setWindow(window) {
        if (busy) return
        error = ""
        action.command = window === "off" ? ["env", "omdrop", "off"] : ["env", "omdrop", "on", window]
        action.running = true
    }

    Process {
        id: reader
        environment: root.environment
        command: ["env", "omdrop", "status"]
        stdout: StdioCollector { id: statusOutput }
        onExited: function(code) {
            root.status = code === 0 && statusOutput.text.trim() ? statusOutput.text.trim()
                : code === 127 ? "Omdrop is unavailable" : "Could not read AirDrop status"
            if (root.refreshPending) Qt.callLater(root.refresh)
        }
    }

    Process {
        id: action
        environment: root.environment
        stderr: StdioCollector { id: actionError }
        onExited: function(code) {
            if (code !== 0) root.error = actionError.text.trim() || "Could not change AirDrop receiving."
            root.refresh()
        }
    }
}
