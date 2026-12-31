import 'dart:io';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class NativeSmsResult {
  const NativeSmsResult({
    required this.phone,
    required this.recipientLabel,
    required this.status,
    required this.message,
  });

  final String phone;
  final String recipientLabel;
  /// One of: queued | sent | failed | unsupported
  final String status;
  final String message;

  Map<String, dynamic> toJson() => {
        'recipient_label': recipientLabel,
        'phone': phone,
        'delivery_status': status,
        'message': message,
      };
}

/// Safe Android SMS Composer & India 112 Emergency Dialer bridge.
///
/// Uses permission-free system intents (ACTION_SENDTO smsto: and ACTION_DIAL tel:)
/// instead of SEND_SMS / SmsManager so the APK complies with Google Play Protect
/// Enhanced Fraud Protection and Google Play SMS policies.
class EmergencyNativeService {
  static const MethodChannel _channel = MethodChannel('com.guardx.app/emergency_native');

  /// Builds an informative offline emergency SMS with GPS + Google Maps link + timestamp.
  static String buildEmergencySmsBody({
    required String userName,
    double? latitude,
    double? longitude,
    DateTime? locationTimestamp,
    required DateTime triggeredAt,
    bool silent = false,
  }) {
    final ts = triggeredAt.toLocal().toString().substring(0, 19);
    final modeTag = silent ? 'SILENT SOS' : 'EMERGENCY SOS';
    final buf = StringBuffer()
      ..writeln('[$modeTag - GuardX]')
      ..writeln('$userName needs immediate help!')
      ..writeln('Time: $ts');
    if (latitude != null && longitude != null) {
      final latStr = latitude.toStringAsFixed(6);
      final lngStr = longitude.toStringAsFixed(6);
      buf.writeln('Location: $latStr, $lngStr');
      buf.writeln('Maps: https://maps.google.com/?q=$latStr,$lngStr');
      if (locationTimestamp != null) {
        final ageMin = DateTime.now().difference(locationTimestamp).inMinutes;
        if (ageMin > 2) {
          buf.writeln('(Last known GPS from ${ageMin}m ago)');
        }
      }
    } else {
      buf.writeln('Location: GPS unavailable on device right now.');
    }
    buf.write('Please call immediately or contact 112.');
    return buf.toString();
  }

  /// Prepares the SMS alert record honestly for the user's Messages app composer.
  /// Silent background SMS (SEND_SMS) is intentionally not used so the app remains
  /// compliant with Google Play Protect and Play Store SMS restrictions.
  Future<NativeSmsResult> prepareSmsAlert({
    required String phone,
    required String recipientLabel,
  }) async {
    return NativeSmsResult(
      phone: phone,
      recipientLabel: recipientLabel,
      status: 'queued',
      message: 'Ready in Messages app (zero SMS permission required — tap Send to dispatch).',
    );
  }

  /// Opens the device's default SMS app pre-filled with trusted contact numbers and the SOS message.
  /// Works completely offline when cellular SMS service is available.
  Future<bool> openSmsComposer({required List<String> phones, required String body}) async {
    final joined = phones.where((p) => p.trim().isNotEmpty).join(';');
    if (Platform.isAndroid) {
      try {
        final ok = await _channel.invokeMethod<bool>(
          'openSmsComposer',
          {'phones': joined, 'message': body},
        );
        if (ok == true) return true;
      } catch (_) {}
    }
    final uri = Uri(scheme: 'smsto', path: joined, queryParameters: {'body': body});
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Direct emergency dial for India (112) or specified number via permission-free ACTION_DIAL.
  Future<bool> dialEmergency([String number = '112']) async {
    if (Platform.isAndroid) {
      try {
        final ok = await _channel.invokeMethod<bool>('dialEmergency', {'number': number});
        if (ok == true) return true;
      } catch (_) {}
    }
    final uri = Uri(scheme: 'tel', path: number);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
