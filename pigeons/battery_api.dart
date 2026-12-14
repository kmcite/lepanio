import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/pigeon/battery_api.g.dart',
    dartOptions: DartOptions(),
    kotlinOut:
        'android/app/src/main/kotlin/com/example/battery_monitor/BatteryApi.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.example.battery_monitor',
    ),
    dartPackageName: 'lepanio',
  ),
)
class BatterySnapshotMessage {
  BatterySnapshotMessage({
    required this.levelPercent,
    required this.isCharging,
    required this.status,
    required this.health,
    required this.powerSource,
    required this.voltageMv,
    required this.currentMicroAmps,
    this.chargingPowerW,
    this.temperatureC,
    this.technology,
    required this.chargeCounterMicroAh,
    required this.currentAverageMicroAmps,
    required this.chargerProfile,
    required this.chargerProtocolDetail,
    required this.adapterMaxCurrentMicroAmps,
    required this.adapterMaxVoltageMicroVolts,
    this.adapterMaxPowerW,
    this.adapterLimitSource,
    required this.invalidCharger,
    this.cycleCount,
    this.stateOfHealthPercent,
    required this.chargingState,
    required this.capacityLevel,
    this.energyCounterNanowattHours,
    this.propertyStatusCode,
    required this.batteryPresent,
    this.broadcastSequence,
    required this.sampledAtMs,
  });

  int levelPercent;
  bool isCharging;
  String status;
  String health;
  String powerSource;
  int voltageMv;
  int currentMicroAmps;
  double? chargingPowerW;
  double? temperatureC;
  String? technology;
  int chargeCounterMicroAh;
  int currentAverageMicroAmps;
  String chargerProfile;
  String chargerProtocolDetail;
  int adapterMaxCurrentMicroAmps;
  int adapterMaxVoltageMicroVolts;
  double? adapterMaxPowerW;
  String? adapterLimitSource;
  bool invalidCharger;
  int? cycleCount;
  int? stateOfHealthPercent;
  String chargingState;
  String capacityLevel;
  int? energyCounterNanowattHours;
  int? propertyStatusCode;
  bool batteryPresent;
  int? broadcastSequence;
  int sampledAtMs;
}

@HostApi()
abstract class BatteryHostApi {
  BatterySnapshotMessage getSnapshot();
}