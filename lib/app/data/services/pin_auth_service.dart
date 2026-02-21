import 'secure_storage_service.dart';

/// Service for PIN authentication
class PinAuthService {
  static final PinAuthService _instance = PinAuthService._internal();
  factory PinAuthService() => _instance;
  PinAuthService._internal();

  final SecureStorageService _secureStorage = SecureStorageService();

  /// Validate PIN requirements
  String? validatePinRequirements(String pin) {
    if (pin.length < 4 || pin.length > 6) {
      return 'PIN must be 4-6 digits';
    }

    if (!RegExp(r'^\d+$').hasMatch(pin)) {
      return 'PIN must contain only numbers';
    }

    // Check for sequential numbers
    if (_isSequential(pin)) {
      return 'PIN cannot be sequential (e.g., 1234)';
    }

    // Check for repeated numbers
    if (_isRepeated(pin)) {
      return 'PIN cannot be all same digits (e.g., 1111)';
    }

    return null;
  }

  /// Check if PIN is sequential
  bool _isSequential(String pin) {
    for (int i = 0; i < pin.length - 1; i++) {
      final current = int.parse(pin[i]);
      final next = int.parse(pin[i + 1]);

      if ((next - current).abs() != 1) {
        return false;
      }
    }
    return true;
  }

  /// Check if PIN is all repeated digits
  bool _isRepeated(String pin) {
    return pin.split('').toSet().length == 1;
  }

  /// Setup new PIN
  Future<bool> setupPin(String pin) async {
    final error = validatePinRequirements(pin);
    if (error != null) {
      return false;
    }

    await _secureStorage.savePin(pin);
    return true;
  }

  /// Validate PIN against saved PIN
  Future<bool> validatePin(String pin) async {
    final savedPin = await _secureStorage.getPin();
    if (savedPin == null) return false;

    return pin == savedPin;
  }

  /// Change PIN
  Future<bool> changePin(String oldPin, String newPin) async {
    final isValid = await validatePin(oldPin);
    if (!isValid) return false;

    return await setupPin(newPin);
  }

  /// Reset PIN (requires biometric or app reinstall)
  Future<void> resetPin() async {
    await _secureStorage.deletePin();
  }

  /// Check if PIN is set
  Future<bool> hasPin() async {
    return await _secureStorage.hasPin();
  }
}
