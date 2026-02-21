import 'package:decoyphrase_app/gen/assets.gen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:local_auth/local_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/pin_input_widget.dart';
import '../../../core/widgets/biometric_button.dart';
import '../auth_controller.dart';

class LockScreenView extends GetView<AuthController> {
  const LockScreenView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo
                  Container(
                    width: 80,
                    height: 80,
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Assets.icons.icon.svg(),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'DecoyPhrase',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Unlock to access your projects',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 48),
                  // Auth methods
                  Obx(() => _buildAuthMethods()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAuthMethods() {
    final settings = controller.authSettings.value;
    final isTimedOut = controller.isTimedOut.value;

    if (isTimedOut) {
      return _buildTimeoutMessage();
    }

    // Both biometric and PIN
    if (settings.isBiometricEnabled && settings.isPinEnabled) {
      return _buildBothMethods();
    }

    // Biometric only
    if (settings.isBiometricEnabled) {
      return _buildBiometricOnly();
    }

    // PIN only
    if (settings.isPinEnabled) {
      return _buildPinOnly();
    }

    // No auth enabled (shouldn't happen ideally, but defensive coding)
    if (!settings.isAuthEnabled) {
      return Center(
        child: ElevatedButton(
          onPressed: () {
            controller.isLocked.value = false;
            Get.offAllNamed('/home');
          },
          child: const Text('Enter App'),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildBothMethods() {
    return Column(
      children: [
        // Biometric button
        FutureBuilder<List<BiometricType>>(
          future: controller.biometricService.getAvailableBiometrics(),
          builder: (context, snapshot) {
            final biometricType = snapshot.data?.isNotEmpty == true
                ? snapshot.data!.first
                : null;

            return BiometricButton(
              biometricType: biometricType,
              onPressed: () async {
                final success = await controller.authenticateWithBiometric();
                if (success) {
                  Get.offAllNamed('/home');
                }
              },
            );
          },
        ),
        const SizedBox(height: 24),
        const Text(
          'or',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        // PIN input
        _buildPinInput(),
      ],
    );
  }

  Widget _buildBiometricOnly() {
    return FutureBuilder<List<BiometricType>>(
      future: controller.biometricService.getAvailableBiometrics(),
      builder: (context, snapshot) {
        final biometricType = snapshot.data?.isNotEmpty == true
            ? snapshot.data!.first
            : null;

        return BiometricButton(
          biometricType: biometricType,
          onPressed: () async {
            final success = await controller.authenticateWithBiometric();
            if (success) {
              Get.offAllNamed('/home');
            }
          },
        );
      },
    );
  }

  Widget _buildPinOnly() {
    return _buildPinInput();
  }

  Widget _buildPinInput() {
    final pinInputKey = GlobalKey<PinInputWidgetState>();

    return Column(
      children: [
        const Text(
          'Enter PIN',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 24),
        Obx(() {
          final failedAttempts = controller.failedAttempts.value;

          return PinInputWidget(
            key: pinInputKey,
            pinLength: 6,
            isError: failedAttempts > 0,
            onCompleted: (pin) async {
              final success = await controller.authenticateWithPin(pin);
              if (success) {
                Get.offAllNamed('/home');
              } else {
                pinInputKey.currentState?.clear();
                Get.snackbar(
                  'Invalid PIN',
                  'Please try again',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          );
        }),
        const SizedBox(height: 24),
        // Failed attempts counter
        Obx(() {
          final failedAttempts = controller.failedAttempts.value;
          if (failedAttempts > 0) {
            return Text(
              'Failed attempts: $failedAttempts/10',
              style: const TextStyle(fontSize: 12, color: AppColors.error),
            );
          }
          return const SizedBox.shrink();
        }),
      ],
    );
  }

  Widget _buildTimeoutMessage() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.error),
      ),
      child: Column(
        children: [
          const Icon(Icons.timer_off, size: 48, color: AppColors.error),
          const SizedBox(height: 16),
          const Text(
            'Too Many Failed Attempts',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: 8),
          Obx(() {
            final attempts = controller.failedAttempts.value;
            final duration = attempts >= 5 ? '5 minutes' : '30 seconds';
            return Text(
              'Please wait $duration before trying again',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            );
          }),
        ],
      ),
    );
  }
}
