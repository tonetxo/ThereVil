package com.theremin.app.utils

fun mapRange(
    value: Float,
    inMin: Float,
    inMax: Float,
    outMin: Float,
    outMax: Float
): Float {
    return (value - inMin) * (outMax - outMin) / (inMax - inMin) + outMin
}

fun clamp(value: Float, min: Float, max: Float): Float {
    return value.coerceIn(min, max)
}
