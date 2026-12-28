import QtQuick
import QtTest
import Quickshell
import Quickshell.Services.Mpris
import "../components"
import "../services"
import "../lib/AlbumGradient.js" as AlbumGradient

ShellRoot {
    QtObject {
        id: queuedPlayer
        property int playbackState: MprisPlaybackState.Stopped
        property string trackArtUrl: MediaService.icon.toString()
        property string trackTitle: ""
        property string trackArtist: ""
        property real position: 123.8
        property real length: 300
        property bool lengthSupported: true
    }

    FloatingWindow {
        visible: true
        implicitWidth: 400
        implicitHeight: 100
        SongInfo {
            id: song
            showCava: false
            titleWidth: 100
            artistWidth: 100
        }
        SongInfo {
            id: alignedSong
            x: 200
        }
    }

    TestCase {
        id: checks
        name: "Media"
        when: false

        function runChecks() {
            const verify = value => { if (!value) throw new Error("Verification failed") }
            const compare = (actual, expected) => {
                if (actual !== expected)
                    throw new Error("Expected " + expected + ", got " + actual)
            }
            const black = Qt.color("#000000")
            const white = Qt.color("#ffffff")
            // A tiny cover with distinct left/right and top/middle/bottom colors.
            const samples = AlbumGradient.sample([
                255, 0, 0, 255,       0, 255, 0, 255,
                255, 0, 255, 255,     0, 255, 255, 255,
                0, 0, 255, 255,       255, 255, 0, 255
            ], 2, 3, 2)
            compare(samples[0].join(","), "#ff0000,#ff00ff,#0000ff")
            compare(samples[1].join(","), "#00ff00,#00ffff,#ffff00")
            const gradient = AlbumGradient.tones(samples, black)
            verify(gradient[0][0].r > gradient[0][0].b)
            verify(gradient[0][2].b > gradient[0][2].r)
            verify(gradient[1][0].g > gradient[1][0].r)
            // Keep subtle differences and neutral pixels intact when already visible.
            const muted = [Qt.color("#8a9099"), Qt.color("#8b919a"), Qt.color("#8c929b")]
            compare(AlbumGradient.tones([muted], black)[0].join(","), muted.join(","))
            compare(String(AlbumGradient.average([255, 0, 0, 255, 255, 255, 255, 255], 2, 0, 2, 0, 1)), "#ff8080")
            for (const bg of [black, white, Qt.color("#24283b"), Qt.color("#eff1f5")]) {
                const adjusted = AlbumGradient.tones([[bg]], bg)[0][0]
                const ratio = AlbumGradient.contrast(AlbumGradient.luminance(adjusted), AlbumGradient.luminance(bg))
                verify(ratio >= 3 && ratio < 3.05)
            }
            compare(AlbumGradient.tones([], black).length, 0)
            compare(AlbumGradient.tones([[null, null, null]], black).length, 0)

            const mpd = { playbackState: MprisPlaybackState.Stopped }
            const browser = { playbackState: MprisPlaybackState.Paused }
            const players = [browser, mpd]
            compare(MediaService.selectPlayer([], mpd), null)
            compare(MediaService.selectPlayer([mpd], null), mpd)
            compare(MediaService.selectPlayer(players, mpd), browser)
            mpd.playbackState = MprisPlaybackState.Playing
            compare(MediaService.selectPlayer(players, browser), mpd)
            mpd.playbackState = MprisPlaybackState.Paused
            compare(MediaService.selectPlayer(players, mpd), mpd)
            browser.playbackState = MprisPlaybackState.Playing
            compare(MediaService.selectPlayer(players, mpd), browser)
            compare(MediaService.selectPlayer([mpd], browser), mpd)

            // A restored queue can keep the same URL through play, pause and stop.
            MediaService.player = queuedPlayer
            compare(MediaService.artUrl, "")
            compare(MediaService.position, 0)
            compare(MediaService.length, 0)
            queuedPlayer.playbackState = MprisPlaybackState.Playing
            compare(MediaService.artUrl, queuedPlayer.trackArtUrl)
            compare(MediaService.position, 123)
            compare(MediaService.length, 300)
            queuedPlayer.position = 480
            compare(MediaService.position, 480)
            queuedPlayer.position = 3
            compare(MediaService.position, 3)
            queuedPlayer.lengthSupported = false
            compare(MediaService.length, 0)
            queuedPlayer.lengthSupported = true
            queuedPlayer.playbackState = MprisPlaybackState.Paused
            compare(MediaService.artUrl, queuedPlayer.trackArtUrl)
            compare(MediaService.position, 3)
            compare(MediaService.length, 300)
            queuedPlayer.playbackState = MprisPlaybackState.Stopped
            compare(MediaService.artUrl, "")
            compare(MediaService.position, 0)
            compare(MediaService.length, 0)
            queuedPlayer.trackArtUrl = "file:///queued-cover.jpg"
            queuedPlayer.position = 18
            queuedPlayer.length = 240
            compare(MediaService.artUrl, "")
            compare(MediaService.position, 0)
            compare(MediaService.length, 0)
            MediaService.player = null

            const alignedTitleRow = alignedSong.children[0]
            const alignedTitle = alignedTitleRow.children[1]
            const alignedArtist = alignedSong.children[1]
            const visualizer = alignedTitleRow.children[0]
            visualizer.visible = true
            wait(50)
            compare(alignedTitle.x + alignedTitle.width, alignedArtist.width)
            visualizer.visible = false
            wait(50)
            compare(alignedTitle.x + alignedTitle.width, alignedArtist.width)
            const title = song.children[0].children[1]
            const artist = song.children[1]
            title.text = "A much longer title that will take more time"
            artist.text = "A shorter artist name"
            wait(100)
            verify(title.scrollDuration > artist.scrollDuration)
            verify(artist.scrollDuration > 0)
            compare(song.scrollElapsed, 0)
            wait(1500)
            compare(song.scrollElapsed, 0)
            wait(650)
            verify(song.scrollElapsed > 0)
            compare(title.elapsed, artist.elapsed)
            compare(title.textOffset, artist.textOffset)

            // Freeze the cycle to inspect both lines at exact shared times.
            song.visible = false
            wait(50)
            song.scrollElapsed = artist.scrollDuration + 50
            compare(artist.textOffset, 0)
            verify(title.textOffset !== 0)
            song.scrollElapsed = song.scrollDuration
            compare(title.textOffset, 0)
            compare(artist.textOffset, 0)

            song.visible = true
            wait(50)
            compare(song.scrollElapsed, 0)
            wait(2100)
            verify(song.scrollElapsed > 0)
            artist.text = "Changed artist metadata"
            wait(50)
            compare(song.scrollElapsed, 0)
            compare(title.textOffset, 0)
            compare(artist.textOffset, 0)

            title.text = "Short"
            artist.text = "Short"
            wait(50)
            compare(song.scrollDuration, 0)
            compare(song.scrollElapsed, 0)

            console.log("PASS direct position, missing duration, and synchronized text cycles")
        }
    }

    Timer {
        interval: 100
        running: true
        onTriggered: {
            try {
                checks.runChecks()
            } finally {
                Qt.quit()
            }
        }
    }
}
