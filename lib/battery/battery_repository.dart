import 'package:lepanio/models/battery_info.dart';
import 'package:lepanio/pigeon/battery_api.g.dart';

/// Thin Dart facade over the Pigeon host API.
class BatteryRepository {
  BatteryRepository({BatteryHostApi? hostApi})
      : _hostApi = hostApi ?? BatteryHostApi();

  final BatteryHostApi _hostApi;

  Future<BatteryInfo> fetchSnapshot() async {
    final message = await _hostApi.getSnapshot();
    return BatteryInfo(
      levelPercent: message.levelPercent.toInt(),
      isCharging: message.isCharging,
      status: message.status,
      health: message.health,
      powerSource: message.powerSource,
      voltageMv: message.voltageMv.toInt(),
      currentMicroAmps: message.currentMicroAmps.toInt(),
      chargingPowerW: message.chargingPowerW,
      temperatureC: message.temperatureC,
      technology: message.technology,
      chargeCounterMicroAh: message.chargeCounterMicroAh.toInt(),
      currentAverageMicroAmps: message.currentAverageMicroAmps.toInt(),
      chargerProfile: message.chargerProfile,
      chargerProtocolDetail: message.chargerProtocolDetail,
      adapterMaxCurrentMicroAmps: message.adapterMaxCurrentMicroAmps.toInt(),
      adapterMaxVoltageMicroVolts: message.adapterMaxVoltageMicroVolts.toInt(),
      adapterMaxPowerW: message.adapterMaxPowerW,
      adapterLimitSource: message.adapterLimitSource,
      invalidCharger: message.invalidCharger,
      cycleCount: message.cycleCount?.toInt(),
      stateOfHealthPercent: message.stateOfHealthPercent?.toInt(),
      chargingState: message.chargingState,
      capacityLevel: message.capacityLevel,
      energyCounterNanowattHours: message.energyCounterNanowattHours?.toInt(),
      propertyStatusCode: message.propertyStatusCode?.toInt(),
      batteryPresent: message.batteryPresent,
      broadcastSequence: message.broadcastSequence?.toInt(),
      sampledAt: DateTime.fromMillisecondsSinceEpoch(message.sampledAtMs.toInt()),
    );
  }
}