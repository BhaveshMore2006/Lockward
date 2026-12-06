/// Conceptual ERD: SETTINGS Table (1:1 with USERS)
/// - setting_id (PK): Unique settings identifier
/// - user_id (FK): References USERS.user_id
/// - biometric_enabled: Enable/disable biometric login
/// - auto_lock_timeout: Session lock duration (e.g., 30s)
/// - clipboard_clear_enabled: Clear system clipboard flag
/// - theme_mode: UI preference (Light / Dark)
class SettingsModel {
  final String settingId;
  final String userId;
  final bool biometricEnabled;
  final int autoLockTimeout;
  final bool clipboardClearEnabled;
  final String themeMode;

  SettingsModel({
    required this.settingId,
    required this.userId,
    this.biometricEnabled = false,
    this.autoLockTimeout = 30,
    this.clipboardClearEnabled = true,
    this.themeMode = 'Light',
  });

  SettingsModel copyWith({
    String? settingId,
    String? userId,
    bool? biometricEnabled,
    int? autoLockTimeout,
    bool? clipboardClearEnabled,
    String? themeMode,
  }) {
    return SettingsModel(
      settingId: settingId ?? this.settingId,
      userId: userId ?? this.userId,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      autoLockTimeout: autoLockTimeout ?? this.autoLockTimeout,
      clipboardClearEnabled: clipboardClearEnabled ?? this.clipboardClearEnabled,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'setting_id': settingId,
      'user_id': userId,
      'biometric_enabled': biometricEnabled,
      'auto_lock_timeout': autoLockTimeout,
      'clipboard_clear_enabled': clipboardClearEnabled,
      'theme_mode': themeMode,
    };
  }

  factory SettingsModel.fromMap(Map<String, dynamic> map, String docId) {
    return SettingsModel(
      settingId: map['setting_id'] ?? docId,
      userId: map['user_id'] ?? '',
      biometricEnabled: map['biometric_enabled'] ?? false,
      autoLockTimeout: map['auto_lock_timeout'] ?? 30,
      clipboardClearEnabled: map['clipboard_clear_enabled'] ?? true,
      themeMode: map['theme_mode'] ?? 'Light',
    );
  }

  factory SettingsModel.defaultSettings(String userId) {
    return SettingsModel(
      settingId: userId,
      userId: userId,
      biometricEnabled: false,
      autoLockTimeout: 30,
      clipboardClearEnabled: true,
      themeMode: 'Light',
    );
  }
}
