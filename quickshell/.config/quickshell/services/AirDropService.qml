pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../core"
import "../island"

Singleton {
    id: root

    property string status: "Not receiving"
    property string error: ""
    property bool busy: false
    property bool sending: false
    property string progress: ""
    property string result: ""
    property string link: ""
    property var request: null
    readonly property bool showingResult: resultTimer.running
    signal transferFinished(bool ok, string message)

    property var peers: []
    property bool scanning: false
    property string discoveryError: ""
    readonly property bool pickerOpen: IslandState.mode === IslandState.airDropSendMode
        || IslandRegistry.sessions.some(s => s.state.mode === s.state.airDropSendMode)
    onPickerOpenChanged: browse(pickerOpen)

    function browse(active) {
        scanning = false
        discoveryError = ""
        peers = []
        command({op: "browse", active: active})
    }

    function setWindow(mode) {
        if (busy) return
        busy = true
        error = ""
        command({op: "window", mode: mode})
    }

    function answer(accept) {
        if (!request) return
        command({op: "answer", id: request.id, accept: accept})
        request = null
    }

    function sendFiles(peer, paths) {
        if (sending || !paths.length) return false
        sending = true
        progress = "Sending to " + (peer.name || peer.id) + "…"
        command({op: "send", id: peer.id, address: peer.address, paths: paths})
        return true
    }

    function showResult(message, url) {
        result = message
        link = url
        resultTimer.restart()
    }

    function handle(event) {
        switch (event.event) {
        case "window":
            busy = false
            status = event.mode === "10m" ? "Receiving for 10 minutes"
                : event.mode === "once" ? "Receiving once" : "Not receiving"
            error = event.error
            if (error && !pickerOpen) showResult(error, "")
            break
        case "request": request = event.request; break
        case "result": showResult(event.message, event.link); break
        case "scanning": scanning = true; break
        case "peers": peers = event.peers; break
        case "discoveryError":
            scanning = false
            discoveryError = event.message
            break
        case "progress":
            progress = event.total ? "Sending · " + Math.floor(100 * event.done / event.total) + "%"
                                   : "Sending…"
            break
        case "sent":
            sending = false
            transferFinished(event.ok, event.message)
            showResult(event.message, "")
            break
        }
    }

    // One helper per shell. A picker can disappear while a send or receiver lives on.
    property string pending: ""
    function command(data) {
        const line = JSON.stringify(data) + "\n"
        if (bridge.connected) bridge.write(line)
        else {
            pending += line
            bridge.running = true
        }
    }

    Timer { id: resultTimer; interval: 4000 }
    Process {
        id: bridge
        property bool connected: false
        command: ["python3", Quickshell.shellPath("scripts/owly_bridge.py")]
        stdinEnabled: true
        onStarted: {
            connected = true
            write(root.pending)
            root.pending = ""
        }
        stdout: SplitParser {
            onRead: data => root.handle(JSON.parse(data))
        }
        onExited: {
            connected = false
            root.pending = ""
            root.request = null
            root.peers = []
            const message = "Owly adapter stopped"
            root.handle({event: "window", mode: "off", error: message})
            if (root.sending) root.handle({event: "sent", ok: false, message: message})
            if (root.pickerOpen) root.handle({event: "discoveryError", message: message})
        }
    }
}
