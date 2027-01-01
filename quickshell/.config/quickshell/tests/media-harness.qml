import QtQuick
import QtTest
import Quickshell
import Quickshell.Services.Mpris
import "../components"
import "../services"
import "../island"
import "../core"
import "../styles"
import "../lib/AlbumGradient.js" as AlbumGradient

ShellRoot {
    QtObject {
        id: queuedPlayer
        property int playbackState: MprisPlaybackState.Stopped
        property string trackArtUrl: "file://" + Quickshell.shellPath("assets/icons/music.svg")
        property string trackTitle: ""
        property string trackArtist: ""
        property real position: 123.8
        property real length: 300
        property bool lengthSupported: true
    }

    FloatingWindow {
        visible: true
        implicitWidth: 400
        implicitHeight: 220
        ViewHost { id: compact; y: 60 }
        NowPlayingWidget { id: expanded; y: 105 }
        MediaHeader { id: header; y: 155 }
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
            const mini = findChild(compact, "compactVisualizer")
            compare(mini.barCount, 6)
            compare(mini.implicitWidth, 23)
            const dots = mini.children[0].children
            const silence = [0, 0, 0, 0, 0, 0]
            for (let i = 0; i < 6; ++i) {
                const pulse = silence.slice()
                pulse[i] = 25
                MiniCavaService.bars = MiniCavaService.smoothFrame(pulse, silence)
                for (let j = 0; j < 6; ++j) {
                    if (j === i) verify(dots[j].height > mini.baseHeight + mini.extraHeight * 0.25)
                    else compare(dots[j].height, mini.barWidth)
                }
            }
            const peak = dots[5].height
            MiniCavaService.bars = MiniCavaService.smoothFrame(silence, MiniCavaService.bars)
            verify(dots[5].height > mini.baseHeight && dots[5].height < peak)
            for (let i = 0; i < 24; ++i)
                MiniCavaService.bars = MiniCavaService.smoothFrame(silence, MiniCavaService.bars)
            compare(dots[5].height, mini.baseHeight)
            console.log("PASS six independent dots, quiet pulses and decay")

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
            // Check all 18 stops together, including transparent regions.
            // Keep the reference values independent of the user's gradient strength.
            const referenceStrength = 0.24
            const cover = [samples[0], samples[1], [null, black, white], ...samples, samples[0]]
            for (const bg of [black, white, Qt.color("#24283b"), Qt.color("#eff1f5")]) {
                const stops = [].concat(...AlbumGradient.tones(cover, bg, referenceStrength))
                compare(stops.length, 18)
                for (const key of ["r", "g", "b"]) {
                    const values = stops.map(c => c[key])
                    verify(Math.max(...values) - Math.min(...values) <= referenceStrength + 0.00002)
                }
                for (const c of stops)
                    verify(AlbumGradient.contrast(AlbumGradient.luminance(c), AlbumGradient.luminance(bg)) >= 3)
            }
            const ramp = [Qt.color("#808080"), Qt.color("#c0c0c0"), white]
            const reduced = AlbumGradient.tones([ramp], black, referenceStrength)[0]
            verify(reduced[0].r < reduced[1].r && reduced[1].r < reduced[2].r)
            const rampSpread = reduced[2].r - reduced[0].r
            verify(rampSpread > 0.085 && rampSpread < 0.095)
            const sum = colors => colors.reduce((total, c) => total + c.r, 0)
            verify(Math.abs(sum(reduced) - sum(ramp)) < 0.00005)
            // Even a patch below the old 25% threshold should blend into its neighbors.
            const patch = [[white], [white], [Qt.color("#cccccc")], [white], [white]]
            const softened = AlbumGradient.tones(patch, black, referenceStrength)
            verify(softened[0][0].r > softened[1][0].r && softened[1][0].r > softened[2][0].r)
            verify(softened[0][0].r - softened[2][0].r < 0.025)
            compare(softened[1][0].r, softened[3][0].r)
            console.log("PASS smooth artwork gradients, average and background contrast")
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
            wait(350)
            const colors = () => mini.children[0].children.slice(0, 6).map(bar =>
                bar.gradient.stops.map(stop => String(stop.color)).join(",")).join("|")
            const before = colors()
            compare(mini.barColors.length, 6)
            verify(!before.includes(String(Theme.textPrimary)))
            for (const mode of ["volume", "workspace"]) {
                StatusManager.show({mode, title: "1", value: 40, icon: ""})
                wait(20)
                verify(!mini.visible)
                StatusManager.visible = false
                verify(mini.visible)
                compare(colors(), before)
                wait(20)
                compare(colors(), before)
            }
            console.log("PASS artwork colors on the first frame after volume and workspace overlays")
            const covers = [compact, expanded, header].map(view => findChild(view, "albumArt"))
            const offsets = () => covers.map(art => art.parent.children[1].x).join(",")
            const playingOffsets = offsets()
            function checkCovers(scale, opacity) {
                for (const art of covers) {
                    compare(art.scale, scale)
                    compare(art.opacity, opacity)
                }
                compare(mini.opacity, opacity)
                compare(mini.scale, 1)
            }
            checkCovers(1, 1)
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
            wait(230)
            checkCovers(0.75, 0.75)
            compare(offsets(), playingOffsets)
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
            wait(230)
            checkCovers(1, 1)
            console.log("PASS paused cover size, opacity and fixed layout in all three views")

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
