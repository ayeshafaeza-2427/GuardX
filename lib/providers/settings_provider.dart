import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app/app_config.dart';

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  static const String _themeKey = 'resq_theme_mode';

  ThemeModeNotifier() : super(ThemeMode.system) {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final index = prefs.getInt(_themeKey);
    if (index != null && index >= 0 && index < ThemeMode.values.length) {
      state = ThemeMode.values[index];
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeKey, mode.index);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettingsState>((ref) {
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

  const AppSettingsState({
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
      lowBatteryModeEnabled:
          lowBatteryModeEnabled ?? this.lowBatteryModeEnabled,
      stealthModeEnabled: stealthModeEnabled ?? this.stealthModeEnabled,
      shakeSensitivity: shakeSensitivity ?? this.shakeSensitivity,
      sosCountdownSeconds: sosCountdownSeconds ?? this.sosCountdownSeconds,
    );
  }
}

class SettingsNotifier extends StateNotifier<AppSettingsState> {
  static const String _shakeKey = 'resq_pref_shake_sos';
  static const String _voiceKey = 'resq_pref_voice_trigger';
  static const String _evidenceKey = 'resq_pref_auto_evidence';
  static const String _lowBatKey = 'resq_pref_low_bat';
  static const String _stealthKey = 'resq_pref_stealth';

  SettingsNotifier()
      : super(AppSettingsState(
          shakeSosEnabled: AppConfig.enableShakeSos,
          voiceTriggerEnabled: AppConfig.enableVoiceTrigger,
          autoEvidenceEnabled: AppConfig.enableAutoEvidence,
          lowBatteryModeEnabled: AppConfig.enableLowBatteryOptimization,
          stealthModeEnabled: AppConfig.enableStealthMode,
          shakeSensitivity: AppConfig.shakeSensitivity,
          sosCountdownSeconds: AppConfig.sosCountdownSeconds,
        )) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    state = state.copyWith(
      shakeSosEnabled: prefs.getBool(_shakeKey) ?? state.shakeSosEnabled,
      voiceTriggerEnabled:
          prefs.getBool(_voiceKey) ?? state.voiceTriggerEnabled,
      autoEvidenceEnabled:
          prefs.getBool(_evidenceKey) ?? state.autoEvidenceEnabled,
      lowBatteryModeEnabled:
          prefs.getBool(_lowBatKey) ?? state.lowBatteryModeEnabled,
      stealthModeEnabled:
          prefs.getBool(_stealthKey) ?? state.stealthModeEnabled,
    );
  }

  void toggleShakeSos(bool value) async {
    state = state.copyWith(shakeSosEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_shakeKey, value);
  }

  void toggleVoiceTrigger(bool value) async {
    state = state.copyWith(voiceTriggerEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_voiceKey, value);
  }

  void toggleAutoEvidence(bool value) async {
    state = state.copyWith(autoEvidenceEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_evidenceKey, value);
  }

  void toggleLowBatteryMode(bool value) async {
    state = state.copyWith(lowBatteryModeEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lowBatKey, value);
  }

  void toggleStealthMode(bool value) async {
    state = state.copyWith(stealthModeEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_stealthKey, value);
  }

  void setShakeSensitivity(double val) =>
      state = state.copyWith(shakeSensitivity: val);
  void setSosCountdown(int sec) =>
      state = state.copyWith(sosCountdownSeconds: sec);
}
