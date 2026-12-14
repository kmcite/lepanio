class BatteryInfo {
  const BatteryInfo({
    required this.levelPercent,
    required this.isCharging,
    required this.status,
    required this.health,
    required this.powerSource,
    required this.voltageMv,
    required this.currentMicroAmps,
    required this.chargingPowerW,
    required this.temperatureC,
    required this.technology,
    required this.chargeCounterMicroAh,
    required this.currentAverageMicroAmps,
    required this.chargerProfile,
    required this.chargerProtocolDetail,
    required this.adapterMaxCurrentMicroAmps,
    required this.adapterMaxVoltageMicroVolts,
    required this.adapterMaxPowerW,
    required this.adapterLimitSource,
    required this.invalidCharger,
    required this.cycleCount,
    required this.stateOfHealthPercent,
    required this.chargingState,
    required this.capacityLevel,
    required this.energyCounterNanowattHours,
    required this.propertyStatusCode,
    required this.batteryPresent,
    required this.broadcastSequence,
    required this.sampledAt,
  });

  final int levelPercent;
  final bool isCharging;
  final String status;
  final String health;
  final String powerSource;
  final int voltageMv;
  final int currentMicroAmps;
  final double? chargingPowerW;
  final double? temperatureC;
  final String? technology;
  final int chargeCounterMicroAh;
  final int currentAverageMicroAmps;

  /// Human-readable guess from adapter limits (PD, proprietary fast, USB, etc.).
  final String chargerProfile;
  /// Caveats and raw numbers behind [chargerProfile].
  final String chargerProtocolDetail;

  final int adapterMaxCurrentMicroAmps;
  final int adapterMaxVoltageMicroVolts;
  final double? adapterMaxPowerW;
  final String? adapterLimitSource;
  final bool invalidCharger;

  final int? cycleCount;
  final int? stateOfHealthPercent;

  final String chargingState;
  final String capacityLevel;

  final int? energyCounterNanowattHours;
  final int? propertyStatusCode;
  final bool batteryPresent;
  final int? broadcastSequence;
  final DateTime sampledAt;
}