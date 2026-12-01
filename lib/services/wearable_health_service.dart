import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:health/health.dart';
import '../models/wearable_health_model.dart';

class WearableSyncOutcome {
  final bool success;
  final bool needsHealthConnectInstall;
  final WearableVitalsSnapshot? snapshot;
  final String message;

  const WearableSyncOutcome({
    required this.success,
    this.needsHealthConnectInstall = false,
    this.snapshot,
    required this.message,
  });
}

class WearableHealthService {
  static final List<HealthDataType> _readTypes = [
    HealthDataType.HEART_RATE,
    HealthDataType.RESTING_HEART_RATE,
    HealthDataType.BLOOD_PRESSURE_SYSTOLIC,
    HealthDataType.BLOOD_PRESSURE_DIASTOLIC,
    HealthDataType.BLOOD_OXYGEN,
  ];

  static String _formatSourceName(String rawSource) {
    final lower = rawSource.toLowerCase();
    if (lower.contains('shealth') || lower.contains('samsung')) {
      return 'Samsung Health (Health Connect)';
    }
    if (lower.contains('google') || lower.contains('fit')) {
      return 'Google Health / Fit';
    }
    if (rawSource.trim().isEmpty) {
      return 'Android Health Connect';
    }
    return rawSource;
  }

  static Future<WearableSyncOutcome> syncLatestWearableVitals() async {
    if (kIsWeb || !Platform.isAndroid) {
      return const WearableSyncOutcome(
        success: false,
        message: 'Wearable sync via Health Connect (Google / Samsung Health) requires an Android phone.',
      );
    }

    try {
      final health = Health();
      await health.configure();

      final sdkStatus = await health.getHealthConnectSdkStatus();
      if (sdkStatus == HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired) {
        return const WearableSyncOutcome(
          success: false,
          needsHealthConnectInstall: true,
          message: 'Please install or update the Health Connect app to bridge Samsung Health & Google Fit.',
        );
      }

      if (sdkStatus != HealthConnectSdkStatus.sdkAvailable) {
        return const WearableSyncOutcome(
          success: false,
          message: 'Android Health Connect is unavailable on this device profile.',
        );
      }

      final permissions = List<HealthDataAccess>.filled(
        _readTypes.length,
        HealthDataAccess.READ,
      );

      final authorized = await health.requestAuthorization(
        _readTypes,
        permissions: permissions,
      );

      if (!authorized) {
        return const WearableSyncOutcome(
          success: false,
          message: 'Health Connect permission was denied. Enable Heart Rate & Blood Pressure read access in Health Connect settings.',
        );
      }

      final now = DateTime.now();
      final startTime = now.subtract(const Duration(days: 7));

      final rawPoints = await health.getHealthDataFromTypes(
        types: _readTypes,
        startTime: startTime,
        endTime: now,
      );

      final points = health.removeDuplicates(rawPoints)
        ..sort((a, b) => b.dateFrom.compareTo(a.dateFrom));

      int? heartRate;
      int? systolic;
      int? diastolic;
      double? spo2;
      String? detectedSource;
      String? detectedModel;

      for (final point in points) {
        final val = point.value;
        if (val is! NumericHealthValue) continue;
        final num numeric = val.numericValue;

        detectedSource ??= point.sourceName;
        detectedModel ??= point.deviceModel;

        switch (point.type) {
          case HealthDataType.RESTING_HEART_RATE:
            heartRate ??= numeric.round();
            break;
          case HealthDataType.HEART_RATE:
            heartRate ??= numeric.round();
            break;
          case HealthDataType.BLOOD_PRESSURE_SYSTOLIC:
            systolic ??= numeric.round();
            break;
          case HealthDataType.BLOOD_PRESSURE_DIASTOLIC:
            diastolic ??= numeric.round();
            break;
          case HealthDataType.BLOOD_OXYGEN:
            // Health Connect sometimes provides 0..100 or 0..1 ratio; normalize cleanly
            final rawPct = numeric.toDouble();
            spo2 ??= rawPct <= 1.0 ? rawPct * 100.0 : rawPct;
            break;
          default:
            break;
        }
      }

      final snapshot = WearableVitalsSnapshot(
        heartRateBpm: heartRate,
        systolicMmHg: systolic,
        diastolicMmHg: diastolic,
        oxygenSaturationPct: spo2,
        sourceApp: _formatSourceName(detectedSource ?? 'Health Connect'),
        deviceModel: detectedModel,
        syncedAt: now,
      );

      if (!snapshot.hasAnyReadings) {
        return WearableSyncOutcome(
          success: true,
          snapshot: snapshot,
          message: 'Connected to Health Connect, but no wearable readings were synced in the last 7 days. Open Samsung Health / Google Fit to sync your watch first.',
        );
      }

      return WearableSyncOutcome(
        success: true,
        snapshot: snapshot,
        message: '✓ Imported live wearable vitals from ${snapshot.sourceApp}!',
      );
    } catch (e) {
      return WearableSyncOutcome(
        success: false,
        message: 'Wearable sync failed: $e',
      );
    }
  }

  static Future<void> promptInstallHealthConnect() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final health = Health();
    await health.configure();
    await health.installHealthConnect();
  }
}
