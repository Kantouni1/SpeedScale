package com.paodeman.speed

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class SpeedScaleTest {
    @Test
    fun scalesSpeedByRatio() {
        assertEquals(5f, SpeedScale.apply(20f, 0.25f), 0.0001f)
    }

    @Test
    fun clampsRatioToOnePercentThroughOneHundredPercent() {
        assertEquals(0.2f, SpeedScale.apply(20f, 0f), 0.0001f)
        assertEquals(20f, SpeedScale.apply(20f, 2f), 0.0001f)
    }

    @Test
    fun preservesInvalidOriginalSpeed() {
        assertEquals(-1f, SpeedScale.apply(-1f, 0.5f), 0f)
        assertTrue(SpeedScale.apply(Float.NaN, 0.5f).isNaN())
    }
}
