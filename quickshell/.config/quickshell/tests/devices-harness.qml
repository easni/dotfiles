import QtQuick
import QtTest
import Quickshell
import Quickshell.Bluetooth
import "../services"
import "../island"
import "../core"
import "../styles"
import "../styles/themes/githublight" as Light

ShellRoot {
    QtObject { id: adapter; property bool enabled: true; property string name: "Test adapter" }
    QtObject {
        id: speaker
        property string name: "SW-208"
        property string address: "AA:BB:CC:DD:EE:FF"
        property string dbusPath: "/test/speaker"
        property bool paired: true
        property bool bonded: true
        property bool connected: true
        property bool blocked: false
        property bool batteryAvailable: false
        property real battery: 0
        property string icon: "audio-speakers"
        property var adapter: null
        property int state: BluetoothDeviceState.Connected
        function connect() { state = BluetoothDeviceState.Connecting }
        function disconnect() { state = BluetoothDeviceState.Disconnecting }
    }
    QtObject {
        id: unsaved
        property string name: "Nearby stranger"
        property bool paired: false
        property bool bonded: false
        property bool connected: false
    }
    FloatingWindow {
        id: window
        visible: true
        implicitWidth: 620; implicitHeight: 640
        color: "#252a33"
        Item {
            id: canvas
            anchors.fill: parent
            Island {
                id: island
                availableWidth: 520; availableHeight: 560
                anchors.horizontalCenter: parent.horizontalCenter
                y: 20
            }
        }
    }
    TestCase {
        id: test
        when: false
        function check(value, message) { if (!value) throw new Error(message) }
        function until(predicate, message) {
            for (let i=0; i<100 && !predicate(); ++i) wait(50)
            check(predicate(), message)
        }
        function grab(name) {
            let saved = false
            canvas.grabToImage(result => saved = result.saveToFile(Quickshell.env("LUCI_TEST_OUTPUT")+"/"+name+".png"))
            until(() => saved, "Screenshot")
        }
        function bluetoothMessages() {
            return NotificationService.history.filter(entry => entry.app === "Luci" && entry.summary.startsWith("Bluetooth "))
        }
        function expectBluetoothMessage(count, summary, name) {
            until(() => bluetoothMessages().length >= count, summary)
            const messages = bluetoothMessages()
            check(messages.length === count && messages[0].summary === summary && messages[0].body === name,
                  "Unexpected Bluetooth notifications")
        }
        function run() {
            speaker.adapter = adapter
            BluetoothService.adapters = [adapter]
            BluetoothService.sourceDevices = [unsaved, speaker]
            BluetoothService.powerDevices = [
                {ready: true, isPresent: true, percentage: 0.12, nativePath: "hid-00:11:22:33:44:55-battery-2"},
                {ready: true, isPresent: true, percentage: 0.99, nativePath: "hid-aa:bb:cc:dd:ee:ff-battery-144"}
            ]
            check(BluetoothService.batteryPercent(speaker) === 99, "Match the HID battery by address")
            speaker.batteryAvailable = true
            check(BluetoothService.batteryPercent(speaker) === 0, "Prefer a reported BlueZ battery, including zero")
            speaker.batteryAvailable = false
            BluetoothService.initialize()
            until(() => BluetoothService.previousConnectionNames !== null, "Bluetooth startup")
            check(bluetoothMessages().length === 0, "Already-connected speaker announced on startup")
            DeviceInfoService.active = false
            IslandController.restoreExpanded()
            wait(350)
            const airDrop = findChild(island, "airDropButton")
            check(airDrop && airDrop.visible, "AirDrop icon on expanded island")
            mouseClick(airDrop)
            until(() => IslandState.mode === IslandState.airDropMode && AirDropService.status === "Not receiving", "Open AirDrop")
            NotificationService.send("Device test", "Unread", "")
            until(() => NotificationService.unreadCount > 0, "Show unread count during AirDrop tests")
            for (const [label, status] of [["On for 10 min", "Receiving for 10 minutes"], ["On once", "Receiving once"], ["Off", "Not receiving"]]) {
                const control = findChild(island, label)
                check(!!control, "Missing AirDrop button " + label)
                mouseClick(control)
                until(() => AirDropService.status === status, label)
            }
            mouseClick(findChild(island, "On once"))
            until(() => AirDropService.request?.sender === "First" && island.showingAirDrop, "Incoming approval")
            wait(350)
            grab("airdrop-approval")
            mouseClick(findChild(island, "airDropDecline"))
            until(() => AirDropService.request?.sender === "Second", "Decline leaves once active")
            wait(350)
            mouseClick(findChild(island, "airDropAccept"))
            until(() => AirDropService.status === "Not receiving" && AirDropService.result === "Received A file.pdf", "Once completes after approval")
            keyClick(Qt.Key_Escape)
            check(IslandState.mode === IslandState.expandedMode && IslandState.islandPinned, "Escape restores expanded island")
            island.edgeDrag = true
            until(() => Math.abs(island.width - 520) < 0.1, "Drop zone matches Control Center width")
            island.availableWidth = 300
            until(() => Math.abs(island.width - 300) < 0.1, "Drop zone fits narrow screens")
            const drop = findChild(island, "islandFileDrop")
            check(findChild(drop, "notificationBadge").visible, "Drop target shows unread badge")
            island.edgeDrag = false
            function openSendPicker() {
                findChild(island, "islandFileDrop").filesDropped(["/tmp/First file.txt", "/tmp/100% #2.pdf"])
                const recipients = findChild(island, "airDropRecipients")
                until(() => recipients && recipients.itemAtIndex(0), "Nearby AirDrop recipient")
                return recipients
            }
            findChild(island, "islandFileDrop").filesDropped(["/tmp/Cancel.txt"])
            check(AirDropService.pickerOpen, "Opening picker")
            IslandController.reset()
            until(() => !AirDropService.pickerOpen && AirDropService.status === "Not receiving", "Cancel during startup")
            openSendPicker()
            check(AirDropService.status === "Not receiving", "Browsing leaves receiving off")
            keyClick(Qt.Key_Escape)
            until(() => !AirDropService.pickerOpen, "Cancel without selecting a recipient")
            const recipients = openSendPicker()
            until(() => recipients.count === 2, "Keep distinct devices with duplicate names")
            until(() => Math.abs(island.width - 300) < 0.1, "Recipient picker fits narrow screens")
            island.availableWidth = 520
            until(() => Math.abs(island.width - 520) < 0.1, "Recipient picker matches Control Center width")
            const pickerBadge = findChild(recipients.parent.parent.parent, "notificationBadge")
            check(pickerBadge && pickerBadge.visible && pickerBadge.mapToItem(island, 0, 0).x > island.width / 2,
                  "Recipient picker shows badge beside centered AirDrop icon")
            mouseClick(recipients.itemAtIndex(0))
            until(() => AirDropService.progress.includes("50%"), "Show send progress")
            until(() => !AirDropService.sending && AirDropService.result === "Sent to Test Mac", "Send both files")
            check(AirDropService.status === "Not receiving", "Send leaves receiving off")
            keyClick(Qt.Key_Escape)
            until(() => IslandState.mode === IslandState.defaultMode && !IslandState.airDropFiles.length, "Dismiss AirDrop send")
            const nextRecipients = openSendPicker()
            wait(350)
            mouseClick(nextRecipients.itemAtIndex(0))
            until(() => AirDropService.sending, "Second send started")
            keyClick(Qt.Key_Escape)
            check(AirDropService.sending && IslandState.mode === IslandState.defaultMode, "Dismiss while sending")
            until(() => !AirDropService.sending && island.showingAirDrop && AirDropService.result === "Sent to Test Mac", "Background result in island")
            IslandController.openControlCenter()
            IslandState.islandPinned = true
            IslandController.openBluetooth()
            check(IslandState.mode === 10 && IslandState.islandPinned, "Open/pin")
            check(!IslandState.modal, "Must remain non-modal")
            check(BluetoothService.devices.length === 1, "Unpaired discovery leaked")
            DeviceInfoService.refresh()
            until(() => !DeviceInfoService.loading, "Helpers timed out")
            check(DeviceInfoService.devices.length === 2, "Receiver devices missing: "+DeviceInfoService.error)
            check(DeviceInfoService.devices[0].battery === 35, "Battery parsing")
            wait(400)
            grab("devices-dark")
            BluetoothService.toggleDevice(speaker)
            check(BluetoothService.busy(speaker), "Disconnect pending")
            speaker.connected = false
            check(BluetoothService.batteryPercent(speaker) === -1, "Hide a disconnected HID battery")
            BluetoothService.reconcile()
            check(!BluetoothService.busy(speaker), "Disconnect completion")
            expectBluetoothMessage(1, "Bluetooth disconnected", speaker.name)
            const feedback = findChild(island, "bluetoothConnectionFeedback")
            check(feedback && feedback.visible && feedback.text.includes(speaker.name), "Disconnect visible in Bluetooth menu")
            speaker.state = BluetoothDeviceState.Disconnected
            BluetoothService.toggleDevice(speaker)
            BluetoothService.operations[speaker.dbusPath].deadline = 0
            BluetoothService.reconcile()
            check(BluetoothService.deviceError(speaker) !== "", "Timeout error")
            BluetoothService.toggleDevice(speaker)
            speaker.connected = true
            BluetoothService.reconcile()
            check(!BluetoothService.deviceError(speaker), "Retry clears error")
            expectBluetoothMessage(2, "Bluetooth connected", speaker.name)
            check(feedback.visible && feedback.text === "Bluetooth connected · " + speaker.name, "Reconnect visible in Bluetooth menu")
            speaker.state = BluetoothDeviceState.Connected
            BluetoothService.toggle()
            BluetoothService.reconcile()
            check(!BluetoothService.enabled, "Power off")
            BluetoothService.toggle()
            BluetoothService.reconcile()
            DeviceInfoService.loading = true
            DeviceInfoService.finishReceiver(1, '{"error":"Receiver access denied. Retry."}')
            check(DeviceInfoService.devices[0].stale, "Failure loses last known reading")
            DeviceInfoService.error = ""
            IslandController.closeBluetooth()
            check(IslandState.mode === 3 && IslandState.islandPinned, "Back restores pin")
            IslandController.openAudio()
            wait(300)
            check(IslandState.mode === IslandState.audioMode, "Audio page")
            until(() => Math.abs(island.width - 520) < 0.1, "Audio matches Control Center width")
            island.availableWidth = 300
            until(() => Math.abs(island.width - 300) < 0.1, "Audio fits narrow screens")
            island.availableWidth = 520
            keyClick(Qt.Key_Escape)
            check(IslandState.mode === 3, "Escape from audio")
            IslandController.openBrightness()
            wait(350)
            check(IslandState.mode === IslandState.brightnessMode && IslandState.islandPinned, "Pinned brightness page")
            check(Math.abs(island.width - 520) < 0.1, "Brightness matches Audio width")
            keyClick(Qt.Key_Escape)
            check(IslandState.mode === 3 && IslandState.islandPinned, "Escape from brightness restores pin")
            IslandController.openBluetooth()
            wait(300)
            mouseMove(canvas, 310, 70)
            mouseMove(canvas, 5, 620)
            wait(400)
            check(IslandState.mode === 10, "Pinned panel collapsed")
            IslandState.islandPinned = false
            mouseMove(canvas,310,70)
            mouseMove(canvas,5,620)
            wait(500)
            check(IslandState.mode === 0, "Unpinned panel did not collapse")
            IslandController.openBluetooth()
            wait(300)
            keyClick(Qt.Key_Escape)
            check(IslandState.mode === 3, "Escape returns to controls")
            IslandController.openBluetooth()
            island.availableWidth = 300
            wait(400)
            check(island.width <= 300.1, "Narrow width")
            grab("devices-narrow")
            for (const key of ['background','surface','surfaceVariant','textPrimary','textSecondary','textMuted','icon','accent','warning','buttonBackground','buttonHover','buttonPressed','borderSubtle']) Theme[key]=Light.Theme[key]
            island.availableWidth = 520
            wait(400)
            grab("devices-light")
            BluetoothService.adapters = []
            speaker.name = "Renamed speaker"
            BluetoothService.sourceDevices = []
            expectBluetoothMessage(3, "Bluetooth disconnected", "Renamed speaker")
            wait(50)
            check(!BluetoothService.available, "Adapter removal")
            console.log("PASS device models, actions, batteries, audio routing, navigation, hover and layouts")
        }
    }
    Timer {
        running: true
        interval: 300
        onTriggered: {
            try { test.run() } catch (e) { console.error("FAIL", e.message, e.stack) }
            Qt.quit()
        }
    }
}
