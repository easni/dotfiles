.pragma library

// Read the canvas left to right, with top, middle and bottom samples per bar.
function sample(pixels, width, height, count) {
    const columns = []
    for (let i = 0; i < count; ++i) {
        const left = Math.floor(i * width / count)
        const right = Math.floor((i + 1) * width / count)
        const column = []
        for (let j = 0; j < 3; ++j) {
            const top = Math.floor(j * height / 3)
            const bottom = Math.floor((j + 1) * height / 3)
            column.push(average(pixels, width, left, right, top, bottom))
        }
        columns.push(column)
    }
    return columns
}

function average(pixels, width, left, right, top, bottom) {
    let r = 0, g = 0, b = 0, total = 0
    for (let y = top; y < bottom; ++y) {
        for (let x = left; x < right; ++x) {
            const k = (y * width + x) * 4
            const alpha = pixels[k + 3]
            r += pixels[k] * alpha
            g += pixels[k + 1] * alpha
            b += pixels[k + 2] * alpha
            total += alpha
        }
    }
    const scale = 255 * total
    return total ? Qt.rgba(r / scale, g / scale, b / scale, 1) : null
}

function luminance(color) {
    const linear = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
    return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b)
}

function contrast(a, b) {
    return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05)
}

function tones(columns, background) {
    if (!columns.some(column => column.some(c => c))) return []

    const bg = luminance(background)
    const target = 3
    const limit = contrast(bg, 1) > contrast(bg, 0) ? 1 : 0
    return columns.map(column => column.map(c => {
        if (!c || contrast(luminance(c), bg) >= target) return c

        // Find the smallest lightness shift that makes this stop visible.
        const shade = l => Qt.hsla(c.hslHue, c.hslSaturation, l, 1)
        let near = c.hslLightness, far = limit
        for (let i = 0; i < 10; ++i) {
            const mid = (near + far) / 2
            if (contrast(luminance(shade(mid)), bg) >= target) far = mid
            else near = mid
        }
        return shade(far)
    }))
}
