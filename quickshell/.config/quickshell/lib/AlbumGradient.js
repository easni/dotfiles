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

function mix(a, b, amount) {
    return Qt.rgba(a.r + (b.r - a.r) * amount,
                   a.g + (b.g - a.g) * amount,
                   a.b + (b.b - a.b) * amount, 1)
}

function minimumShift(visible) {
    let near = 0, far = 1
    for (let i = 0; i < 10; ++i) {
        const mid = (near + far) / 2
        if (visible(mid)) far = mid
        else near = mid
    }
    return far
}

function smoothLine(line) {
    // Blend across neighboring stops, repeating the edge so the mean stays fixed.
    return line.map((c, i) => {
        const neighbors = mix(line[i - 1] ?? c, line[i + 1] ?? c, 0.5)
        return mix(c, neighbors, 0.5)
    })
}

// Fraction of each smoothed local color to keep alongside the cover average.
function tones(columns, background, strength = 0.50) {
    const colors = [].concat(...columns).filter(c => c)
    if (!colors.length) return []

    const mean = key => colors.reduce((sum, c) => sum + c[key], 0) / colors.length
    const center = Qt.rgba(mean("r"), mean("g"), mean("b"), 1)

    // Soften isolated patches both vertically and across bars, then pull
    // every sample toward the cover average by the same proportion.
    const vertical = columns.map(column => smoothLine(column.map(c => c ?? center)))
    const rows = vertical[0].map((_, y) => smoothLine(vertical.map(column => column[y])))
    const palette = columns.map((column, x) => column.map((_, y) => mix(center, rows[y][x], strength)))

    const bg = luminance(background)
    const target = 3
    const limit = contrast(bg, 1) > contrast(bg, 0) ? 1 : 0
    // Averaging dissimilar hues can reduce contrast. Move the palette together
    // toward white or black only if needed, without widening its spread.
    const edge = Qt.rgba(limit, limit, limit, 1)
    const stops = [].concat(...palette)
    const visible = amount => stops.every(c => contrast(luminance(mix(c, edge, amount)), bg) >= target)
    if (visible(0)) return palette
    const shift = minimumShift(visible)
    return palette.map(column => column.map(c => mix(c, edge, shift)))
}
