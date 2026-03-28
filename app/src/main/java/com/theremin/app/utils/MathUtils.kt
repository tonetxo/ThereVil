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
