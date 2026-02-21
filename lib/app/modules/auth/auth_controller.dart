import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/auth_settings_model.dart';
import '../../data/services/biometric_auth_service.dart';
import '../../data/services/pin_auth_service.dart';

/// Controller for authentication state management
class AuthController extends GetxController {
  static AuthController get to => Get.find();

  final BiometricAuthService _biometricService = BiometricAuthService();
  final PinAuthService _pinService = PinAuthService();

  // Public getters for services (needed by views)
  BiometricAuthService get biometricService => _biometricService;
  PinAuthService get pinService => _pinService;

  // Observables
  final authSettings = const AuthSettings().obs;
  // BUG FIX #001: Default locked state should depend on whether auth is actually enabled and required
  // We initialize as false first, and let _loadSettings determine if it should be locked
  final isLocked = false.obs;
  final isBiometricAvailable = false.obs;
  final failedAttempts = 0.obs;
  final isTimedOut = false.obs;

  DateTime? _lastBackgroundTime;

  @override
  void onInit() {
    super.onInit();
    _loadSettings();
    _checkBiometricAvailability();
  }

  /// Load auth settings from storage
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = prefs.getString('auth_settings');

      if (settingsJson != null) {
        final json = jsonDecode(settingsJson) as Map<String, dynamic>;
        final settings = AuthSettings.fromJson(json);
        authSettings.value = settings;

        // Apply lock state based on settings
        if (settings.isAuthEnabled && settings.requireAuthOnStartup) {
          isLocked.value = true;
        } else {
          isLocked.value = false;
        }
      }
    } catch (e) {
      // Use default settings
    }
  }

  /// Save auth settings to storage
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = jsonEncode(authSettings.value.toJson());
      await prefs.setString('auth_settings', settingsJson);
    } catch (e) {
      // Handle error
    }
  }

  /// Check if biometric is available on device
  Future<void> _checkBiometricAvailability() async {
    isBiometricAvailable.value = await _biometricService.isBiometricAvailable();
  }

  /// Setup authentication (called from setup screen)
  Future<bool> setupAuth({
    required bool enableBiometric,
    required bool enablePin,
    String? pin,
  }) async {
    try {
      // Validate inputs
      if (enablePin && pin == null) {
        Get.snackbar('Error', 'PIN is required');
        return false;
      }

      // Setup PIN if enabled
      if (enablePin && pin != null) {
        final success = await _pinService.setupPin(pin);
        if (!success) {
          Get.snackbar('Error', 'Failed to setup PIN');
          return false;
        }
      }

      // Update settings
      authSettings.value = authSettings.value.copyWith(
        isAuthEnabled: enableBiometric || enablePin,
        isBiometricEnabled: enableBiometric,
        isPinEnabled: enablePin,
      );

      await _saveSettings();
      return true;
    } catch (e) {
      Get.snackbar('Error', 'Failed to setup authentication');
      return false;
    }
  }

  /// Authenticate with biometric
  Future<bool> authenticateWithBiometric() async {
    try {
      final success = await _biometricService.authenticate(
        reason: 'Authenticate to access your mapping projects',
      );

      if (success) {
        _onAuthSuccess();
      }

      return success;
    } catch (e) {
      return false;
    }
  }

  /// Authenticate with PIN
  Future<bool> authenticateWithPin(String pin) async {
    try {
      final success = await _pinService.validatePin(pin);

      if (success) {
        _onAuthSuccess();
        failedAttempts.value = 0;
      } else {
        _onAuthFailed();
      }

      return success;
    } catch (e) {
      return false;
    }
  }

  /// Handle successful authentication
  void _onAuthSuccess() {
    isLocked.value = false;
    failedAttempts.value = 0;
    isTimedOut.value = false;
  }

  /// Handle failed authentication
  void _onAuthFailed() {
    failedAttempts.value++;

    if (failedAttempts.value >= 3) {
      _startTimeout();
    }
  }

  /// Start timeout after failed attempts
  void _startTimeout() {
    isTimedOut.value = true;

    // 30 seconds timeout for 3 attempts
    // 5 minutes timeout for 5+ attempts
    final timeoutDuration = failedAttempts.value >= 5
        ? const Duration(minutes: 5)
        : const Duration(seconds: 30);

    Future.delayed(timeoutDuration, () {
      isTimedOut.value = false;
      failedAttempts.value = 0;
    });
  }

  /// Lock the app
  void lockApp() {
    if (authSettings.value.isAuthEnabled) {
      isLocked.value = true;
      _lastBackgroundTime = DateTime.now();
    }
  }

  /// Check if auth is required (called on app resume)
  void checkAuthRequired() {
    if (!authSettings.value.isAuthEnabled) return;
    if (!authSettings.value.requireAuthOnResume) return;

    if (_lastBackgroundTime != null) {
      final duration = DateTime.now().difference(_lastBackgroundTime!);
      final autoLockDuration = Duration(
        seconds: authSettings.value.autoLockDuration,
      );

      if (duration >= autoLockDuration) {
        isLocked.value = true;
      }
    }
  }

  /// Update auth settings
  Future<void> updateSettings(AuthSettings newSettings) async {
    authSettings.value = newSettings;
    await _saveSettings();
  }

  /// Disable authentication
  Future<void> disableAuth() async {
    authSettings.value = authSettings.value.copyWith(
      isAuthEnabled: false,
      isBiometricEnabled: false,
      isPinEnabled: false,
    );

    await _pinService.resetPin();
    await _saveSettings();
    isLocked.value = false;
  }

  /// Change PIN
  Future<bool> changePin(String oldPin, String newPin) async {
    return await _pinService.changePin(oldPin, newPin);
  }

  /// Check if setup is required (first time)
  Future<bool> isSetupRequired() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeenSetup = prefs.getBool('has_seen_auth_setup') ?? false;
    return !hasSeenSetup;
  }

  /// Mark setup as completed
  Future<void> markSetupCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_auth_setup', true);
  }

  /// Skip setup (can enable later in settings)
  Future<void> skipSetup() async {
    await markSetupCompleted();
    isLocked.value = false;
  }
}
