import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/terminal_button.dart';
import '../../../core/widgets/pin_input_widget.dart';
import '../auth_controller.dart';

class AuthSetupView extends GetView<AuthController> {
  const AuthSetupView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              // Logo/Icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.lock_outline,
                  size: 40,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 24),
              // Title
              const Text(
                'Secure Your Data',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              // Subtitle
              const Text(
                'Protect your mapping projects with biometric or PIN authentication',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 48),
              // Setup options
              _AuthSetupForm(),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthSetupForm extends StatefulWidget {
  @override
  State<_AuthSetupForm> createState() => _AuthSetupFormState();
}

class _AuthSetupFormState extends State<_AuthSetupForm> {
  final AuthController _authController = Get.find();
  bool _useBiometric = false;
  bool _usePin = false;
  String? _pin;
  bool _isSettingUpPin = false;
  final GlobalKey<PinInputWidgetState> _pinInputKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    final available = _authController.isBiometricAvailable.value;
    if (available) {
      setState(() {
        _useBiometric = true;
      });
    }
  }

  Future<void> _handleSetup() async {
    if (!_useBiometric && !_usePin) {
      Get.snackbar(
        'Error',
        'Please select at least one authentication method',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (_usePin && _pin == null) {
      setState(() {
        _isSettingUpPin = true;
      });
      return;
    }

    final success = await _authController.setupAuth(
      enableBiometric: _useBiometric,
      enablePin: _usePin,
      pin: _pin,
    );

    if (success) {
      // Only mark as completed if this is first-time setup
      final isFirstTime = await _authController.isSetupRequired();
      if (isFirstTime) {
        await _authController.markSetupCompleted();
      }

      _authController.isLocked.value = false;

      Get.snackbar(
        'Success',
        'Authentication setup completed',
        snackPosition: SnackPosition.BOTTOM,
      );

      // Navigate back to home
      Get.offAllNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSettingUpPin) {
      return _buildPinSetup();
    }

    return Column(
      children: [
        // Biometric option
        Obx(() {
          final isAvailable = _authController.isBiometricAvailable.value;
          return _buildOption(
            title: 'Biometric Authentication',
            subtitle: isAvailable
                ? 'Use fingerprint or face ID'
                : 'Not available on this device',
            value: _useBiometric,
            enabled: isAvailable,
            onChanged: (value) {
              setState(() {
                _useBiometric = value;
              });
            },
          );
        }),
        const SizedBox(height: 16),
        // PIN option
        _buildOption(
          title: 'PIN Code',
          subtitle: 'Use 4-6 digit PIN',
          value: _usePin,
          enabled: true,
          onChanged: (value) {
            setState(() {
              _usePin = value;
            });
          },
        ),
        const SizedBox(height: 48),
        // Buttons
        SizedBox(
          width: double.infinity,
          child: TerminalButton(
            label: 'Continue',
            icon: Icons.arrow_forward,
            onPressed: _handleSetup,
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () async {
            await _authController.skipSetup();
            Get.offAllNamed('/home');
          },
          child: const Text(
            'Skip for now',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _buildOption({
    required String title,
    required String subtitle,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: value ? AppColors.accent : AppColors.border,
          width: value ? 2 : 1,
        ),
      ),
      child: CheckboxListTile(
        value: value,
        enabled: enabled,
        onChanged: enabled ? (val) => onChanged(val ?? false) : null,
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: enabled ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        activeColor: AppColors.accent,
        checkColor: AppColors.background,
      ),
    );
  }

  Widget _buildPinSetup() {
    return Column(
      children: [
        const Text(
          'Set Your PIN',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Enter a 4-6 digit PIN',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 48),
        PinInputWidget(
          key: _pinInputKey,
          pinLength: 6,
          onCompleted: (pin) async {
            final error = _authController.pinService.validatePinRequirements(
              pin,
            );
            if (error != null) {
              Get.snackbar(
                'Invalid PIN',
                error,
                snackPosition: SnackPosition.BOTTOM,
              );
              _pinInputKey.currentState?.clear();
              return;
            }

            setState(() {
              _pin = pin;
              _isSettingUpPin = false;
            });

            await _handleSetup();
          },
        ),
        const SizedBox(height: 24),
        TextButton(
          onPressed: () {
            setState(() {
              _isSettingUpPin = false;
              _usePin = false;
            });
          },
          child: const Text(
            'Back',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
