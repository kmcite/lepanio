package com.example.battery_monitor

import android.content.Context

class BatteryHostApiImpl(context: Context) : BatteryHostApi {
    private val reader = BatteryReader(context)

    override fun getSnapshot(): BatterySnapshotMessage = reader.readSnapshot()
}