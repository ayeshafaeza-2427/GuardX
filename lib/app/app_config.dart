class AppConfig {
  static const String appName = 'ResQ AI';
  static const String appVersion = '1.0.0';
  
  // Set demoMode to true to allow full app functionality without API credentials
  static bool demoMode = true;
  
  // Feature Toggles
  static bool enableShakeSos = true;
  static bool enableVoiceTrigger = true;
  static bool enableAutoEvidence = true;
  static bool enableLowBatteryOptimization = false;
  static bool enableStealthMode = false;
  
  // Sensitivity settings
  static double shakeSensitivity = 2.5; // Threshold g-force
  static int sosCountdownSeconds = 3;
}
