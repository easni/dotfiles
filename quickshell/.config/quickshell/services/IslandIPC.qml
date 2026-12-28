import Quickshell
import Quickshell.Io
import "../core"

Scope {
    id: root
    property var targetSession: IslandRegistry.target
    IpcHandler {
        target: "luci"
        function togglePlayback() { MediaService.togglePlayback() }
        function nextTrack() { MediaService.nextTrack() }
        function previousTrack() { MediaService.previousTrack() }
        function brightnessStep(amount: int) { root.targetSession?.displayBrightness.step(amount) }
        function brightnessSet(percent: int) { root.targetSession?.displayBrightness.setBrightness(percent) }
        function openBluetooth() { IslandRegistry.dispatch("openBluetooth", root.targetSession) }
        function openAppLauncher() { IslandRegistry.dispatch("openAppLauncher", root.targetSession) }
        function openClipboard() { IslandRegistry.dispatch("openClipboard", root.targetSession) }
        function openNotifications() { IslandRegistry.dispatch("openNotifications", root.targetSession) }
        function toggleControlCenter() { IslandRegistry.dispatch("toggleControlCenter", root.targetSession) }
        function markNotificationsRead() { NotificationService.markRead() }
        function clearNotifications() { NotificationService.clear() }
        function openPowerMenu() { IslandRegistry.dispatch("openPowerMenu", root.targetSession) }
        function openExpandedHome() { IslandRegistry.dispatch("openExpandedHome", root.targetSession) }
        function reset() { IslandRegistry.dispatch("reset", root.targetSession) }
        function openWallpaperSelector() { IslandRegistry.dispatch("openWallpaperSelector", root.targetSession) }
        function openThemeSelector() { IslandRegistry.dispatch("openThemeSelector", root.targetSession) }
    }
}
