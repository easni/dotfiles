pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    property var player: null

    property string title: ""
    property string artist: ""
    // MPD can publish the last queued cover even when stopped after login.
    readonly property string artUrl: hasPlayer ? player.trackArtUrl : ""

    property bool isPlaying: false
    readonly property bool isPaused: player?.playbackState === MprisPlaybackState.Paused

    property int position: 0
    property int length: 0

    property url icon: Qt.resolvedUrl("../assets/icons/music.svg")

    property string subtitle:
        hasPlayer
            ? title
            : "Nothing Playing"

    readonly property bool hasPlayer: player !== null && player.playbackState !== MprisPlaybackState.Stopped

    // Stopping or resuming a queued track needn't change its MPRIS timestamps.
    onHasPlayerChanged: {
        updatePosition(player?.position)
        updateLength(player?.length)
    }

    function selectPlayer(players, current) {
        // Keep the same target after pausing, even with other paused players.
        for (const state of [MprisPlaybackState.Playing, MprisPlaybackState.Paused]) {
            if (current && current.playbackState === state && players.includes(current))
                return current
            const match = players.find(p => p.playbackState === state)
            if (match)
                return match
        }
        // A stopped daemon can still accept Play without occupying the island.
        return players[0] ?? null
    }

    function updatePosition(rawPosition) {
        position = hasPlayer && Number.isFinite(rawPosition) ? Math.max(0, Math.floor(rawPosition)) : 0
    }

    function updateLength(rawLength) {

        // Quickshell falls back to position when the player has no duration.
        length = hasPlayer && player.lengthSupported &&
            Number.isFinite(rawLength) && rawLength > 0 ? rawLength : 0
    }

    function updatePlayer() {

        player = selectPlayer(Mpris.players.values, player)
        if (!player) {

            title = ""
            artist = ""

            isPlaying = false
            position = 0
            length = 0

            return
        }

        title = player.trackTitle
        artist = player.trackArtist
        isPlaying = player.playbackState === MprisPlaybackState.Playing

        updatePosition(player.position)
        updateLength(player.length)
    }

    function formatTime(seconds) {

        if (!seconds || seconds < 0)
            return "0:00"

        let minutes = Math.floor(seconds / 60)
        let secs = Math.floor(seconds % 60)

        return minutes + ":" + (secs < 10 ? "0" + secs : secs)
    }

    function togglePlayback() {

        if (!player)
            return

        player.togglePlaying()
    }

    function nextTrack() {

        if (!player)
            return

        player.next()
    }

    function previousTrack() {

        if (!player)
            return

        player.previous()
    }

    Timer {
        interval: 1000
        repeat: true
        running: true

        onTriggered: root.updatePlayer()
    }

    Connections {

        target: player

        function onTrackTitleChanged() {
            root.title = player.trackTitle
            root.updateLength(player.length)
        }

        function onTrackArtistChanged() {
            root.artist = player.trackArtist
            root.updateLength(player.length)
        }

        function onPlaybackStateChanged() {
            root.isPlaying = player.playbackState === MprisPlaybackState.Playing
        }

        function onPositionChanged() {
            root.updatePosition(player.position)
        }

        function onLengthChanged() {

            if (!player)
                return

            root.updateLength(player.length)
        }

        function onLengthSupportedChanged() {
            root.updateLength(player.length)
        }
    }

    Component.onCompleted: updatePlayer()
}
