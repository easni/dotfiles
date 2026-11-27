pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../core"
import "../island"

Singleton {
    id: root

    property string status: "Checking status…"
    property string error: ""
    readonly property bool busy: action.running
    readonly property bool sending: sender.running
    signal windowChanged(bool ok)
    signal transferFinished(bool ok, string message)
    property bool refreshPending: false
    readonly property bool pickerOpen: IslandState.mode === IslandState.airDropSendMode
        || IslandRegistry.sessions.some(s => s.state.mode === s.state.airDropSendMode)
    property bool stopAfterPicker: false
    onPickerOpenChanged: {
        if (pickerOpen) stopAfterPicker = true
        else Qt.callLater(stopReceiverIfIdle)
    }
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

    function stopReceiverIfIdle() {
        if (!stopAfterPicker || pickerOpen || sending || busy) return
        stopAfterPicker = false
        action.automaticStop = true
        setWindow("off")
    }

    function sendFiles(peer, paths) {
        if (sending || !paths.length) return false
        sender.recipient = peer.name || peer.mac
        sender.command = ["env", "omdrop", "send", "--to", peer.mac, "--"].concat(paths)
        sender.running = true
        return true
    }

    // Owned by the shell so dismissing the picker or unplugging its screen
    // does not interrupt a transfer the user already started.
    Process {
        id: sender
        property string recipient
        environment: root.environment
        stderr: StdioCollector { id: sendError }
        onExited: function(code) {
            const ok = code === 0
            const message = ok ? "Sent to " + recipient : sendError.text.trim() || "Could not send to " + recipient
            root.transferFinished(ok, message)
            NotificationService.send("AirDrop", ok ? "Transfer complete" : "Transfer failed", message)
            Qt.callLater(root.stopReceiverIfIdle)
        }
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
        property bool automaticStop: false
        environment: root.environment
        stderr: StdioCollector { id: actionError }
        onExited: function(code) {
            if (code !== 0) root.error = actionError.text.trim() || "Could not change AirDrop receiving."
            if (automaticStop && code !== 0) NotificationService.send("AirDrop", "Could not turn off receiving", root.error)
            automaticStop = false
            root.refresh()
            root.windowChanged(code === 0)
            Qt.callLater(root.stopReceiverIfIdle)
        }
    }
}
