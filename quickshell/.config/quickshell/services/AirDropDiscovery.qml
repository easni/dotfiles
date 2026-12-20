import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property bool active: true
    property var peers: []
    property string error: ""
    property bool ready: false
    property bool waitingForWindow: false
    readonly property bool scanning: active && ready

    function prepare() {
        error = ""
        ready = false
        if (AirDropService.busy) waitingForWindow = true
        else status.running = true
    }
    Component.onCompleted: prepare()

    Connections {
        target: AirDropService
        function onWindowChanged(ok) {
            if (!root.waitingForWindow || !AirDropService.pickerOpen) return
            root.waitingForWindow = false
            if (!ok) root.error = AirDropService.error
            else status.running = true
        }
    }
    Process {
        id: status
        environment: AirDropService.environment
        command: ["env", "omdrop", "status", "--json"]
        stdout: StdioCollector { id: stateOutput }
        onExited: function(code) {
            if (!AirDropService.pickerOpen) return
            try {
                const state = JSON.parse(stateOutput.text)
                if (code !== 0 || typeof state.receiving !== "boolean") throw Error()
                // Omdrop's timed windows force the radio off even during a send.
                // Let the picker and the sender jointly determine this window's lifetime.
                if (state.receiving && state.mode === "forever") root.ready = true
                else if (!status.openRequested) {
                    status.openRequested = true
                    root.waitingForWindow = true
                    AirDropService.setWindow("forever")
                } else root.error = "Could not start the AirDrop send window."
            } catch (e) { root.error = "Could not read Omdrop status." }
        }
        property bool openRequested: false
    }
    function retry() {
        status.openRequested = false
        prepare()
    }

    // The fast table tracks arrivals and departures while the slower lookup
    // wakes nearby devices and fills Omdrop's address-to-name cache.
    Timer {
        interval: 3500; repeat: true; triggeredOnStart: true; running: root.scanning
        onTriggered: if (!table.running) table.running = true
    }
    Process {
        id: table
        environment: AirDropService.environment
        command: ["env", "omdrop", "peers", "--json"]
        stdout: StdioCollector { id: tableOutput }
        stderr: StdioCollector { id: tableError }
        onExited: function(code) {
            if (!root.scanning) return
            let rows = []
            try { rows = JSON.parse(tableOutput.text) } catch (e) {}
            if (code !== 0 && !/No devices found yet/i.test(tableError.text)) {
                root.error = tableError.text.trim() || "Could not discover nearby devices."
                root.ready = false
            }
            const seen = new Set()
            const list = []
            for (const row of (Array.isArray(rows) ? rows : [])) {
                if (!row || !/^([0-9a-f]{2}:){5}[0-9a-f]{2}$/i.test(row.mac) || seen.has(row.mac)) continue
                seen.add(row.mac)
                list.push({mac: row.mac, name: row.name || ""})
            }
            list.sort((a, b) => a.mac.localeCompare(b.mac))
            if (JSON.stringify(list) !== JSON.stringify(root.peers)) root.peers = list
        }
    }
    Timer {
        interval: 20000; repeat: true; triggeredOnStart: true; running: root.scanning
        onTriggered: if (!names.running) names.running = true
    }
    Process {
        id: names
        environment: AirDropService.environment
        command: ["env", "omdrop", "peers", "-n", "--json"]
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: if (root.scanning && !table.running) table.running = true
    }
    onScanningChanged: if (!scanning && names.running) names.signal(15)
}
