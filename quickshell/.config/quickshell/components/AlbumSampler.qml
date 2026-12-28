import QtQuick
import "../styles"
import "../lib/AlbumGradient.js" as AlbumGradient

Canvas {
    required property string source
    required property size sourceSize
    required property int barCount
    property string loadedSource: ""
    property var samples: []
    // Theme changes only need a new contrast check on the original samples.
    readonly property var barColors: AlbumGradient.tones(samples, Theme.background)

    // Sample only on artwork changes, independently of the audio frame rate.
    visible: false
    width: barCount * 9
    height: 45

    onSourceChanged: {
        if (loadedSource) unloadImage(loadedSource)
        samples = []
        loadedSource = source
        if (source) loadImage(source)
    }
    onImageLoaded: requestPaint()
    onAvailableChanged: if (available) requestPaint()
    onPaint: {
        if (!source || !isImageLoaded(source)) return

        // Match the square, center-cropped Image.PreserveAspectCrop thumbnail.
        const side = Math.min(sourceSize.width, sourceSize.height)
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        ctx.drawImage(source, (sourceSize.width - side) / 2, (sourceSize.height - side) / 2,
                      side, side, 0, 0, width, height)
        samples = AlbumGradient.sample(ctx.getImageData(0, 0, width, height).data, width, height, barCount)
    }
}
