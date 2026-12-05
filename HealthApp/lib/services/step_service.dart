import 'dart:async';

import 'package:flutter/services.dart';

import '../data/store.dart';

/// Bridges to the Android hardware step counter (see MainActivity.kt).
class StepService {
  static const _method = MethodChannel('healthapp/steps_method');
  static const _events = EventChannel('healthapp/steps');

  static StreamSubscription? _sub;
  static bool available = false;
  static bool permitted = false;

  static Future<void> init({bool askPermission = true}) async {
    try {
      available = await _method.invokeMethod<bool>('isAvailable') ?? false;
      if (!available) return;
      permitted = await _method.invokeMethod<bool>('hasPermission') ?? false;
      if (!permitted && askPermission) {
        permitted = await _method.invokeMethod<bool>('requestPermission') ?? false;
      }
      if (permitted) _listen();
    } on PlatformException {
      available = false;
    } on MissingPluginException {
      available = false;
    }
  }

  static void _listen() {
    _sub ??= _events.receiveBroadcastStream().listen((v) {
      if (v is int) store.onSensorSteps(v);
    }, onError: (_) {});
  }

  static double distanceKm(int steps) => steps * 0.762 / 1000;
  static double calories(int steps) => steps * 0.04;
}
