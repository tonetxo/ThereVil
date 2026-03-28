package com.theremin.app.vision

import org.junit.Assert.*
import org.junit.Test

class FingerStatesTest {

    @Test
    fun `activeCount returns zero when no fingers active`() {
        val states = FingerStates(
            thumb = false,
            index = false,
            middle = false,
            ring = false,
            pinky = false
        )
        assertEquals(0, states.activeCount())
    }

    @Test
    fun `activeCount returns five when all fingers active`() {
        val states = FingerStates(
            thumb = true,
            index = true,
            middle = true,
            ring = true,
            pinky = true
        )
        assertEquals(5, states.activeCount())
    }

    @Test
    fun `activeCount returns correct count for partial activation`() {
        val states = FingerStates(
            thumb = true,
            index = false,
            middle = true,
            ring = false,
            pinky = true
        )
        assertEquals(3, states.activeCount())
    }

    @Test
    fun `getActiveFingers returns fist emoji when no fingers active`() {
        val states = FingerStates(
            thumb = false,
            index = false,
            middle = false,
            ring = false,
            pinky = false
        )
        assertEquals("✊", states.getActiveFingers())
    }

    @Test
    fun `getActiveFingers returns thumb emoji when only thumb active`() {
        val states = FingerStates(
            thumb = true,
            index = false,
            middle = false,
            ring = false,
            pinky = false
        )
        assertEquals("👍", states.getActiveFingers())
    }

    @Test
    fun `getActiveFingers returns multiple emojis for multiple fingers`() {
        val states = FingerStates(
            thumb = true,
            index = true,
            middle = false,
            ring = false,
            pinky = true
        )
        assertEquals("👍👆🤙", states.getActiveFingers())
    }

    @Test
    fun `getActiveFingers returns all fingers in correct order`() {
        val states = FingerStates(
            thumb = true,
            index = true,
            middle = true,
            ring = true,
            pinky = true
        )
        assertEquals("👍👆🖕💍🤙", states.getActiveFingers())
    }

    @Test
    fun `getActiveFingers order is preserved`() {
        val statesOnlyIndex = FingerStates(false, true, false, false, false)
        val statesOnlyMiddle = FingerStates(false, false, true, false, false)
        val statesOnlyPinky = FingerStates(false, false, true, false, true)
        
        assertEquals("👆", statesOnlyIndex.getActiveFingers())
        assertEquals("🖕", statesOnlyMiddle.getActiveFingers())
        assertEquals("🖕🤙", statesOnlyPinky.getActiveFingers())
    }
}