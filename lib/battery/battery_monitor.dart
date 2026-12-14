import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:lepanio/battery/battery_repository.dart';
import 'package:lepanio/battery/battery_stream_state.dart';

/// Streams composited snapshots from the native [BatteryHostApi] (Pigeon).
class BatteryMonitor {
  BatteryMonitor._({BatteryRepository? repository})
      : _repository = repository ?? BatteryRepository();

  static final BatteryMonitor instance = BatteryMonitor._();

  final BatteryRepository _repository;

  static const _invalidReading = -2147483648;
  static const _historyLength = 48;

  final List<double> _currentHistoryMa = [];

  Stream<BatteryStreamState> watch({
    Duration interval = const Duration(seconds: 1),
  }) async* {
    if (!Platform.isAndroid) {
      yield const BatteryStreamState(
        error: 'Battery monitor runs on Android only.',
      );
      return;
    }

    while (true) {
      yield await _compose();
      await Future<void>.delayed(interval);
    }
  }

  Future<BatteryStreamState> _compose() async {
    try {
      final snapshot = await _repository.fetchSnapshot();
      final microAmps = snapshot.currentMicroAmps;
      if (microAmps != _invalidReading) {
        _currentHistoryMa.add(microAmps / 1000.0);
        while (_currentHistoryMa.length > _historyLength) {
          _currentHistoryMa.removeAt(0);
        }
      }
      return BatteryStreamState(
        snapshot: snapshot,
        currentHistoryMa: List.unmodifiable(_currentHistoryMa),
      );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('BatteryMonitor: $e\n$st');
      }
      return BatteryStreamState(
        error: e.toString(),
        currentHistoryMa: List.unmodifiable(_currentHistoryMa),
      );
    }
  }
}