package com.example.battery_monitor

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import java.io.File
import kotlin.math.abs

class BatteryReader(private val context: Context) {

    companion object {
        private const val STATE_OF_HEALTH_PROPERTY = 10
    }

    fun readSnapshot(): BatterySnapshotMessage {
        val appContext = context.applicationContext
        val batteryManager =
            appContext.getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        val sticky = readStickyIntent(appContext)

        val capacity = safeInt { batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) }
        val currentNow =
            safeInt { batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW) }
        val currentAvg =
            safeInt { batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_AVERAGE) }
        val chargeCounter =
            safeInt { batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER) }
        val stateOfHealth = safeInt { batteryManager.getIntProperty(STATE_OF_HEALTH_PROPERTY) }
        val energyCounter =
            safeLong { batteryManager.getLongProperty(BatteryManager.BATTERY_PROPERTY_ENERGY_COUNTER) }

        val isCharging =
            runCatching { batteryManager.isCharging }.getOrElse {
                sticky.status == BatteryManager.BATTERY_STATUS_CHARGING ||
                    sticky.status == BatteryManager.BATTERY_STATUS_FULL
            }

        val levelPercent = sticky.levelPercent ?: sanitizeCapacity(capacity)
        val plugged = sticky.plugged ?: 0
        val statusCode = sticky.status ?: if (isCharging) BatteryManager.BATTERY_STATUS_CHARGING
        else BatteryManager.BATTERY_STATUS_DISCHARGING
        val healthCode = sticky.health ?: BatteryManager.BATTERY_HEALTH_UNKNOWN
        val invalidCharger = sticky.invalidCharger

        val sysfs = probeSysfs()
        val merged = mergeAdapterLimits(
            sticky.maxChargingCurrentMicroAmps,
            sticky.maxChargingVoltageMicroVolts,
            sysfs,
        )
        val charger = inferChargerProfile(
            plugged = plugged,
            maxCurrentMicroAmps = merged.currentMicroAmps,
            maxVoltageMicroVolts = merged.voltageMicroVolts,
            invalidCharger = invalidCharger,
            isCharging = isCharging,
            limitSource = merged.sourceLabel,
            batteryChargeType = sysfs.batteryChargeType,
            fastChargeEnabled = sysfs.fastChargeEnabled,
        )

        val voltageMv = sticky.voltageMv
        val chargingPowerW = chargingPowerWatts(voltageMv, currentNow)
        val adapterMaxPowerW =
            adapterMaxPowerW(merged.currentMicroAmps.takeIf { it > 0 }, merged.voltageMicroVolts.takeIf { it > 0 })

        return BatterySnapshotMessage(
            levelPercent = levelPercent.coerceIn(0, 100).toLong(),
            isCharging = isCharging,
            status = statusLabel(statusCode),
            health = healthLabel(healthCode),
            powerSource = plugLabel(plugged, isCharging),
            voltageMv = voltageMv.toLong(),
            currentMicroAmps = currentNow.toLong(),
            chargingPowerW = chargingPowerW,
            temperatureC = sticky.temperatureC,
            technology = sticky.technology,
            chargeCounterMicroAh = chargeCounter.toLong(),
            currentAverageMicroAmps = currentAvg.toLong(),
            chargerProfile = charger.first,
            chargerProtocolDetail = charger.second,
            adapterMaxCurrentMicroAmps = merged.currentMicroAmps.toLong(),
            adapterMaxVoltageMicroVolts = merged.voltageMicroVolts.toLong(),
            adapterMaxPowerW = adapterMaxPowerW,
            adapterLimitSource = merged.sourceLabel,
            invalidCharger = invalidCharger,
            cycleCount = sticky.cycleCount?.toLong(),
            stateOfHealthPercent = nullablePercent(stateOfHealth)?.toLong(),
            chargingState = chargingStateLabel(sticky.chargingStatus),
            capacityLevel = capacityLevelLabel(sticky.capacityLevel),
            energyCounterNanowattHours = nullableLong(energyCounter)?.toLong(),
            propertyStatusCode = sticky.status?.toLong(),
            batteryPresent = sticky.present,
            broadcastSequence = sticky.sequence?.toLong(),
            sampledAtMs = System.currentTimeMillis(),
        )
    }

    private data class StickyIntent(
        val levelPercent: Int? = null,
        val voltageMv: Int = 0,
        val status: Int? = null,
        val health: Int? = null,
        val plugged: Int? = null,
        val temperatureC: Double? = null,
        val technology: String? = null,
        val maxChargingCurrentMicroAmps: Int? = null,
        val maxChargingVoltageMicroVolts: Int? = null,
        val invalidCharger: Boolean = false,
        val cycleCount: Int? = null,
        val chargingStatus: Int? = null,
        val capacityLevel: Int? = null,
        val present: Boolean = true,
        val sequence: Int? = null,
    )

    private data class SysfsLimits(
        val maxCurrentMicroAmps: Int? = null,
        val maxVoltageMicroVolts: Int? = null,
        val sourceLabel: String? = null,
        val fastChargeEnabled: Boolean? = null,
        val batteryChargeType: String? = null,
    )

    private data class MergedLimits(
        val currentMicroAmps: Int,
        val voltageMicroVolts: Int,
        val sourceLabel: String?,
    )

    private fun readStickyIntent(context: Context): StickyIntent {
        val filter = IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        val intent = context.registerReceiver(null, filter) ?: return StickyIntent()

        val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
        val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
        val status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
        val health = intent.getIntExtra(BatteryManager.EXTRA_HEALTH, -1)
        val plugged = intent.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0)
        val voltage = intent.getIntExtra(BatteryManager.EXTRA_VOLTAGE, -1)
        val tempRaw = intent.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, -1)
        val maxCurrent = intent.getIntExtra("max_charging_current", -1)
        val maxVoltage = intent.getIntExtra("max_charging_voltage", -1)
        val invalidCharger = intent.getIntExtra("invalid_charger", 0) != 0
        val cycleCount = intent.getIntExtra(BatteryManager.EXTRA_CYCLE_COUNT, -1)
        val chargingStatus = intent.getIntExtra(BatteryManager.EXTRA_CHARGING_STATUS, -1)
        val capacityLevel = intent.getIntExtra(BatteryManager.EXTRA_CAPACITY_LEVEL, -1)
        val sequence = intent.getIntExtra("seq", -1)
        val present = intent.getBooleanExtra(BatteryManager.EXTRA_PRESENT, true)
        val technology = intent.getStringExtra(BatteryManager.EXTRA_TECHNOLOGY)

        val levelPercent =
            if (level >= 0 && scale > 0) (level * 100) / scale else null
        val temperatureC = if (tempRaw >= 0) tempRaw / 10.0 else null

        return StickyIntent(
            levelPercent = levelPercent,
            voltageMv = if (voltage > 0) voltage else 0,
            status = status.takeIf { it >= 0 },
            health = health.takeIf { it >= 0 },
            plugged = plugged,
            temperatureC = temperatureC,
            technology = technology,
            maxChargingCurrentMicroAmps = maxCurrent.takeIf { it > 0 },
            maxChargingVoltageMicroVolts = maxVoltage.takeIf { it > 0 },
            invalidCharger = invalidCharger,
            cycleCount = cycleCount.takeIf { it >= 0 },
            chargingStatus = chargingStatus.takeIf { it >= 0 },
            capacityLevel = capacityLevel,
            present = present,
            sequence = sequence.takeIf { it >= 0 },
        )
    }

    private fun probeSysfs(): SysfsLimits {
        val root = "/sys/class/power_supply"
        val adapterSupplies = listOf(
            "usb", "ac", "main", "pc_port", "wireless", "charger",
            "mtk-slave-charger", "mtk-master-charger",
        )
        val currentAttrs = listOf(
            "current_max", "input_current_limit", "input_current_now",
            "constant_charge_current_max", "charge_control_limit",
        )
        val voltageAttrs = listOf(
            "voltage_max", "constant_charge_voltage_max", "voltage_now",
        )

        data class Sample(
            val supply: String,
            val current: Int?,
            val voltage: Int?,
        ) {
            fun power(): Double {
                val i = current ?: 0
                var v = voltage ?: 0
                if (v == 0 && i > 0) v = 5_000_000
                return (i / 1e6) * (v / 1e6)
            }
        }

        val samples = mutableListOf<Sample>()
        for (supply in adapterSupplies) {
            val base = "$root/$supply"
            val current = maxAcrossAttrs(base, currentAttrs)
            val voltage = maxAcrossAttrs(base, voltageAttrs)
            if (current != null || voltage != null) {
                samples.add(Sample(supply, current, voltage))
            }
        }
        val batteryBase = "$root/battery"
        samples.add(
            Sample(
                "battery",
                maxAcrossAttrs(batteryBase, currentAttrs),
                maxAcrossAttrs(batteryBase, voltageAttrs),
            )
        )

        val best = samples.maxByOrNull { it.power() }
        val fastMode = readIntFile("$root/usb/fastcharge_mode")
        val chargeType = readTextFile("$root/battery/charge_type")?.trim()

        return SysfsLimits(
            maxCurrentMicroAmps = best?.current,
            maxVoltageMicroVolts = best?.voltage,
            sourceLabel = best?.let { "sysfs:${it.supply}" },
            fastChargeEnabled = fastMode?.let { it == 1 },
            batteryChargeType = chargeType,
        )
    }

    private fun maxAcrossAttrs(base: String, attrs: List<String>): Int? {
        var max: Int? = null
        for (attr in attrs) {
            val v = readIntFile("$base/$attr") ?: continue
            max = if (max == null) v else maxOf(max, v)
        }
        return max
    }

    private fun readTextFile(path: String): String? {
        return runCatching {
            val file = File(path)
            if (!file.canRead()) return null
            file.readText().trim()
        }.getOrNull()
    }

    private fun readIntFile(path: String): Int? {
        val raw = readTextFile(path) ?: return null
        val parsed = raw.toIntOrNull() ?: return null
        return normalizeUnits(path, parsed)
    }

    private fun normalizeUnits(path: String, value: Int): Int {
        val isCurrent = path.contains("current") || path.contains("icl")
        val isVoltage = path.contains("voltage")
        if (isCurrent && value in 1 until 50_000) return value * 1000
        if (isVoltage && value in 1 until 1000) return value * 1_000_000
        if (isVoltage && value in 1000 until 100_000) return value * 1000
        return value
    }

    private fun mergeAdapterLimits(
        intentMicroAmps: Int?,
        intentMicroVolts: Int?,
        sysfs: SysfsLimits,
    ): MergedLimits {
        val cur = pickLarger(intentMicroAmps, sysfs.maxCurrentMicroAmps)
        val volt = pickLarger(intentMicroVolts, sysfs.maxVoltageMicroVolts)
        val hasIntent = (intentMicroAmps ?: 0) > 0 || (intentMicroVolts ?: 0) > 0
        val hasSysfs = (sysfs.maxCurrentMicroAmps ?: 0) > 0 || (sysfs.maxVoltageMicroVolts ?: 0) > 0
        val source = when {
            hasIntent && hasSysfs -> "intent+sysfs"
            hasSysfs -> sysfs.sourceLabel ?: "sysfs"
            hasIntent -> "intent"
            else -> null
        }
        return MergedLimits(cur, volt, source)
    }

    private fun pickLarger(a: Int?, b: Int?): Int {
        val validA = if (a != null && a > 0) a else 0
        val validB = if (b != null && b > 0) b else 0
        return when {
            validA == 0 -> validB
            validB == 0 -> validA
            else -> maxOf(validA, validB)
        }
    }

    private fun inferChargerProfile(
        plugged: Int,
        maxCurrentMicroAmps: Int,
        maxVoltageMicroVolts: Int,
        invalidCharger: Boolean,
        isCharging: Boolean,
        limitSource: String?,
        batteryChargeType: String?,
        fastChargeEnabled: Boolean?,
    ): Pair<String, String> {
        if (!isCharging || plugged == 0) {
            return "Not charging" to
                "No active power negotiation while on battery."
        }
        if (invalidCharger) {
            return "Unsupported adapter" to "System flagged invalid_charger."
        }
        val maxVa = maxVoltageMicroVolts / 1_000_000.0
        val maxAa = maxCurrentMicroAmps / 1_000_000.0
        val capW = if (maxVa > 0 && maxAa > 0) maxVa * maxAa else null
        val capText = capW?.let { String.format("%.1f W ceiling", it) } ?: "limits N/A"
        val src = limitSource?.let { " ($it)" }.orEmpty()
        val limitsText =
            if (maxCurrentMicroAmps > 0 || maxVoltageMicroVolts > 0) {
                String.format(
                    "Max %.2f A · %.2f V · %s%s.",
                    maxAa,
                    maxVa,
                    capText,
                    src,
                )
            } else {
                "Max I/V from power_supply sysfs."
            }
        val xiaomiHint = buildString {
            if (!batteryChargeType.isNullOrEmpty()) append(" charge_type=$batteryChargeType;")
            when (fastChargeEnabled) {
                true -> append(" fastcharge_mode=1;")
                false -> append(" fastcharge_mode=0;")
                null -> {}
            }
        }
        val ganNote =
            " GaN/PD type not exposed to apps—only electrical limits."

        val profile = when (plugged) {
            4 -> "Wireless"
            8 -> "Dock"
            1 -> if (capW != null && capW >= 45) "AC fast charge" else "Wall AC"
            2 -> when {
                maxVoltageMicroVolts > 5_500_000 -> "USB PD / PPS"
                maxCurrentMicroAmps >= 2_400_000 -> "USB Type-C high current"
                maxCurrentMicroAmps >= 1_000_000 -> "USB fast"
                else -> "Standard USB 5 V"
            }
            else -> "Unknown source"
        }
        return profile to "$limitsText$xiaomiHint$ganNote"
    }

    private fun safeInt(block: () -> Int): Int =
        runCatching { block() }.getOrElse { Int.MIN_VALUE }

    private fun safeLong(block: () -> Long): Long =
        runCatching { block() }.getOrElse { Long.MIN_VALUE }

    private fun sanitizeCapacity(value: Int): Int =
        if (value in 0..100) value else 0

    private fun nullablePercent(value: Int): Int? =
        if (value == Int.MIN_VALUE || value < 0 || value > 100) null else value

    private fun nullableLong(value: Long): Int? =
        if (value == Long.MIN_VALUE) null else value.toInt()

    private fun chargingPowerWatts(voltageMv: Int, currentMicroAmps: Int): Double? {
        if (voltageMv <= 0 || currentMicroAmps == 0 || currentMicroAmps == Int.MIN_VALUE) return null
        return (voltageMv / 1000.0) * (currentMicroAmps / 1_000_000.0)
    }

    private fun adapterMaxPowerW(microAmps: Int?, microVolts: Int?): Double? {
        if (microAmps == null || microVolts == null || microAmps <= 0 || microVolts <= 0) return null
        return (microAmps / 1_000_000.0) * (microVolts / 1_000_000.0)
    }

    private fun statusLabel(code: Int) = when (code) {
        BatteryManager.BATTERY_STATUS_CHARGING -> "Charging"
        BatteryManager.BATTERY_STATUS_DISCHARGING -> "Discharging"
        BatteryManager.BATTERY_STATUS_NOT_CHARGING -> "Not charging"
        BatteryManager.BATTERY_STATUS_FULL -> "Full"
        else -> "Unknown"
    }

    private fun healthLabel(code: Int) = when (code) {
        BatteryManager.BATTERY_HEALTH_GOOD -> "Good"
        BatteryManager.BATTERY_HEALTH_OVERHEAT -> "Overheat"
        BatteryManager.BATTERY_HEALTH_DEAD -> "Dead"
        BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE -> "Over voltage"
        BatteryManager.BATTERY_HEALTH_UNSPECIFIED_FAILURE -> "Failure"
        BatteryManager.BATTERY_HEALTH_COLD -> "Cold"
        else -> "Unknown"
    }

    private fun chargingStateLabel(code: Int?) = when (code) {
        1 -> "Normal"
        2 -> "Too cold"
        3 -> "Too hot"
        4 -> "Long-life mode"
        5 -> "Adaptive charging"
        0 -> "Invalid"
        null -> "Not reported"
        else -> "Code $code"
    }

    private fun capacityLevelLabel(code: Int?) = when (code) {
        null, in Int.MIN_VALUE..-1 -> "Not reported"
        0 -> "Unknown"
        1 -> "Critical"
        2 -> "Low"
        3 -> "Normal"
        4 -> "High"
        5 -> "Full"
        else -> "Level $code"
    }

    private fun plugLabel(plugged: Int, isCharging: Boolean) = when {
        !isCharging && plugged == 0 -> "On battery"
        plugged == BatteryManager.BATTERY_PLUGGED_AC -> "AC adapter"
        plugged == BatteryManager.BATTERY_PLUGGED_USB -> "USB"
        plugged == BatteryManager.BATTERY_PLUGGED_WIRELESS -> "Wireless"
        plugged == 8 -> "Dock"
        plugged != 0 -> "Connected ($plugged)"
        else -> "Unplugged"
    }
}