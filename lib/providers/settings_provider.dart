import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../app/app_config.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettingsState>((ref) {
  return SettingsNotifier();
});

class AppSettingsState {
  final bool shakeSosEnabled;
  final bool voiceTriggerEnabled;
  final bool autoEvidenceEnabled;
  final bool lowBatteryModeEnabled;
  final bool stealthModeEnabled;
  final double shakeSensitivity;
  final int sosCountdownSeconds;

  AppSettingsState({
    required this.shakeSosEnabled,
    required this.voiceTriggerEnabled,
    required this.autoEvidenceEnabled,
    required this.lowBatteryModeEnabled,
    required this.stealthModeEnabled,
    required this.shakeSensitivity,
    required this.sosCountdownSeconds,
  });

  AppSettingsState copyWith({
    bool? shakeSosEnabled,
    bool? voiceTriggerEnabled,
    bool? autoEvidenceEnabled,
    bool? lowBatteryModeEnabled,
    bool? stealthModeEnabled,
    double? shakeSensitivity,
    int? sosCountdownSeconds,
  }) {
    return AppSettingsState(
      shakeSosEnabled: shakeSosEnabled ?? this.shakeSosEnabled,
      voiceTriggerEnabled: voiceTriggerEnabled ?? this.voiceTriggerEnabled,
      autoEvidenceEnabled: autoEvidenceEnabled ?? this.autoEvidenceEnabled,
      lowBatteryModeEnabled: lowBatteryModeEnabled ?? this.lowBatteryModeEnabled,
      stealthModeEnabled: stealthModeEnabled ?? this.stealthModeEnabled,
      shakeSensitivity: shakeSensitivity ?? this.shakeSensitivity,
      sosCountdownSeconds: sosCountdownSeconds ?? this.sosCountdownSeconds,
    );
  }
}

class SettingsNotifier extends StateNotifier<AppSettingsState> {
  SettingsNotifier()
      : super(AppSettingsState(
          shakeSosEnabled: AppConfig.enableShakeSos,
          voiceTriggerEnabled: AppConfig.enableVoiceTrigger,
          autoEvidenceEnabled: AppConfig.enableAutoEvidence,
          lowBatteryModeEnabled: AppConfig.enableLowBatteryOptimization,
          stealthModeEnabled: AppConfig.enableStealthMode,
          shakeSensitivity: AppConfig.shakeSensitivity,
          sosCountdownSeconds: AppConfig.sosCountdownSeconds,
        ));

  void toggleShakeSos(bool value) => state = state.copyWith(shakeSosEnabled: value);
  void toggleVoiceTrigger(bool value) => state = state.copyWith(voiceTriggerEnabled: value);
  void toggleAutoEvidence(bool value) => state = state.copyWith(autoEvidenceEnabled: value);
  void toggleLowBatteryMode(bool value) => state = state.copyWith(lowBatteryModeEnabled: value);
  void toggleStealthMode(bool value) => state = state.copyWith(stealthModeEnabled: value);
  void setShakeSensitivity(double val) => state = state.copyWith(shakeSensitivity: val);
  void setSosCountdown(int sec) => state = state.copyWith(sosCountdownSeconds: sec);
}
