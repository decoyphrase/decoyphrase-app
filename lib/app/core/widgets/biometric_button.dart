import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../theme/app_colors.dart';

/// Biometric authentication button
class BiometricButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final BiometricType? biometricType;
  final bool isEnabled;

  const BiometricButton({
    super.key,
    this.onPressed,
    this.biometricType,
    this.isEnabled = true,
  });

  @override
  State<BiometricButton> createState() => _BiometricButtonState();
}

class _BiometricButtonState extends State<BiometricButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  IconData _getIcon() {
    if (widget.biometricType == BiometricType.face) {
      return Icons.face;
    } else if (widget.biometricType == BiometricType.fingerprint) {
      return Icons.fingerprint;
    }
    return Icons.fingerprint;
  }

  String _getLabel() {
    if (widget.biometricType == BiometricType.face) {
      return 'Use Face ID';
    } else if (widget.biometricType == BiometricType.fingerprint) {
      return 'Use Fingerprint';
    }
    return 'Use Biometric';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: widget.isEnabled ? _pulseAnimation.value : 1.0,
              child: child,
            );
          },
          child: InkWell(
            onTap: widget.isEnabled ? widget.onPressed : null,
            borderRadius: BorderRadius.circular(40),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.isEnabled
                    ? AppColors.accent.withValues(alpha: 0.1)
                    : AppColors.surface,
                border: Border.all(
                  color: widget.isEnabled ? AppColors.accent : AppColors.border,
                  width: 2,
                ),
              ),
              child: Icon(
                _getIcon(),
                size: 40,
                color: widget.isEnabled
                    ? AppColors.accent
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _getLabel(),
          style: TextStyle(
            fontSize: 13,
            color: widget.isEnabled
                ? AppColors.textPrimary
                : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
