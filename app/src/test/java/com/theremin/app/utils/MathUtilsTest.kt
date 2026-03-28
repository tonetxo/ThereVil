package com.theremin.app.utils

import org.junit.Assert.*
import org.junit.Test

class MathUtilsTest {

    @Test
    fun `mapRange simple mapping`() {
        val result = mapRange(5f, 0f, 10f, 0f, 100f)
        assertEquals(50f, result, 0.001f)
    }

    @Test
    fun `mapRange negative input`() {
        val result = mapRange(-5f, -10f, 0f, 0f, 100f)
        assertEquals(50f, result, 0.001f)
    }

    @Test
    fun `mapRange negative output`() {
        val result = mapRange(5f, 0f, 10f, -100f, 0f)
        assertEquals(-50f, result, 0.001f)
    }

    @Test
    fun `mapRange both negative`() {
        val result = mapRange(-5f, -10f, 0f, -200f, -100f)
        assertEquals(-150f, result, 0.001f)
    }

    @Test
    fun `mapRange identity when input equals output range`() {
        val result = mapRange(123.456f, 0f, 200f, 0f, 200f)
        assertEquals(123.456f, result, 0.001f)
    }

    @Test
    fun `mapRange reverses range`() {
        val result = mapRange(100f, 0f, 100f, 100f, 0f)
        assertEquals(0f, result, 0.001f)
    }

    @Test
    fun `mapRange extrapolation beyond input range`() {
        val result = mapRange(150f, 0f, 100f, 0f, 1000f)
        assertEquals(1500f, result, 0.001f)
    }

    @Test
    fun `mapRange zero to zero`() {
        val result = mapRange(0f, 0f, 10f, 0f, 100f)
        assertEquals(0f, result, 0.001f)
    }

    @Test
    fun `mapRange max to max`() {
        val result = mapRange(10f, 0f, 10f, 0f, 100f)
        assertEquals(100f, result, 0.001f)
    }

    @Test
    fun `mapRange fractional values`() {
        val result = mapRange(0.5f, 0f, 1f, 200f, 400f)
        assertEquals(300f, result, 0.001f)
    }

    @Test
    fun `mapRange large range difference`() {
        val result = mapRange(1f, 0f, 2f, 0f, 1000000f)
        assertEquals(500000f, result, 0.001f)
    }
}