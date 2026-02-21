class AuthSettings {
  final bool isAuthEnabled;
  final bool isBiometricEnabled;
  final bool isPinEnabled;
  final bool requireAuthOnStartup;
  final bool requireAuthOnResume;
  final int autoLockDuration; // seconds

  const AuthSettings({
    this.isAuthEnabled = false,
    this.isBiometricEnabled = false,
    this.isPinEnabled = false,
    this.requireAuthOnStartup = true,
    this.requireAuthOnResume = true,
    this.autoLockDuration = 30,
  });

  AuthSettings copyWith({
    bool? isAuthEnabled,
    bool? isBiometricEnabled,
    bool? isPinEnabled,
    bool? requireAuthOnStartup,
    bool? requireAuthOnResume,
    int? autoLockDuration,
  }) {
    return AuthSettings(
      isAuthEnabled: isAuthEnabled ?? this.isAuthEnabled,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
      isPinEnabled: isPinEnabled ?? this.isPinEnabled,
      requireAuthOnStartup: requireAuthOnStartup ?? this.requireAuthOnStartup,
      requireAuthOnResume: requireAuthOnResume ?? this.requireAuthOnResume,
      autoLockDuration: autoLockDuration ?? this.autoLockDuration,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isAuthEnabled': isAuthEnabled,
      'isBiometricEnabled': isBiometricEnabled,
      'isPinEnabled': isPinEnabled,
      'requireAuthOnStartup': requireAuthOnStartup,
      'requireAuthOnResume': requireAuthOnResume,
      'autoLockDuration': autoLockDuration,
    };
  }

  factory AuthSettings.fromJson(Map<String, dynamic> json) {
    return AuthSettings(
      isAuthEnabled: json['isAuthEnabled'] ?? false,
      isBiometricEnabled: json['isBiometricEnabled'] ?? false,
      isPinEnabled: json['isPinEnabled'] ?? false,
      requireAuthOnStartup: json['requireAuthOnStartup'] ?? true,
      requireAuthOnResume: json['requireAuthOnResume'] ?? true,
      autoLockDuration: json['autoLockDuration'] ?? 30,
    );
  }
}
