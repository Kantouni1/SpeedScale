package com.paodeman.speed

/** Android Location#getSpeed returns metres per second. */
object SpeedScale {
    fun apply(originalMetersPerSecond: Float, ratio: Float): Float {
        if (!originalMetersPerSecond.isFinite() || originalMetersPerSecond < 0f) {
            return originalMetersPerSecond
        }
        if (!ratio.isFinite()) return originalMetersPerSecond
        return originalMetersPerSecond * ratio.coerceIn(0.01f, 1f)
    }
}
