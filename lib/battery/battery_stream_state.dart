import 'package:lepanio/models/battery_info.dart';

/// One uniform emission from [BatteryMonitor]: composed metrics + live history.
class BatteryStreamState {
  const BatteryStreamState({
    this.snapshot,
    this.error,
    this.currentHistoryMa = const [],
  });

  final BatteryInfo? snapshot;
  final String? error;
  final List<double> currentHistoryMa;

  bool get hasData => snapshot != null;
}