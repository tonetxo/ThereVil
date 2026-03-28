package com.theremin.app.utils

import org.junit.Assert.*
import org.junit.Test

class SmoothFilterTest {

    @Test
    fun `first value returns same value`() {
        val filter = SmoothFilter(alpha = 0.5f)
        val result = filter.filter(10f)
        assertEquals(10f, result, 0.001f)
    }

    @Test
    fun `second value applies smoothing`() {
        val filter = SmoothFilter(alpha = 0.5f)
        filter.filter(10f)
        val result = filter.filter(20f)
        assertEquals(15f, result, 0.001f)
    }

    @Test
    fun `higher alpha more sensitive`() {
        val filterHigh = SmoothFilter(alpha = 0.8f)
        filterHigh.filter(10f)
        val resultHigh = filterHigh.filter(20f)
        
        val filterLow = SmoothFilter(alpha = 0.2f)
        filterLow.filter(10f)
        val resultLow = filterLow.filter(20f)
        
        assertTrue(resultHigh > resultLow)
    }

    @Test
    fun `reset clears state`() {
        val filter = SmoothFilter(alpha = 0.5f)
        filter.filter(10f)
        filter.reset()
        
        val result = filter.filter(5f)
        assertEquals(5f, result, 0.001f)
    }

    @Test
    fun `alpha of 1 returns raw values`() {
        val filter = SmoothFilter(alpha = 1.0f)
        filter.filter(10f)
        
        assertEquals(20f, filter.filter(20f), 0.001f)
        assertEquals(30f, filter.filter(30f), 0.001f)
    }

    @Test
    fun `alpha of 0 never changes from first value`() {
        val filter = SmoothFilter(alpha = 0.0f)
        filter.filter(10f)
        
        assertEquals(10f, filter.filter(20f), 0.001f)
        assertEquals(10f, filter.filter(30f), 0.001f)
    }

    @Test
    fun `handles negative values`() {
        val filter = SmoothFilter(alpha = 0.5f)
        filter.filter(-10f)
        val result = filter.filter(-20f)
        
        assertEquals(-15f, result, 0.001f)
    }

    @Test
    fun `handles zero values`() {
        val filter = SmoothFilter(alpha = 0.5f)
        val result = filter.filter(0f)
        
        assertEquals(0f, result, 0.001f)
    }
}