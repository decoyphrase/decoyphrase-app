import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'app/routes/app_pages.dart';
import 'app/data/providers/local_storage_service.dart';
import 'app/data/services/word_dataset_service.dart';
import 'app/core/theme/app_theme.dart';
import 'app/modules/auth/auth_controller.dart';

import 'dart:io';
import 'package:flutter/foundation.dart'; // For kIsWeb
import 'package:window_manager/window_manager.dart';
// Ensure I can use AppColors or just Colors

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize window manager for desktop
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    await windowManager.ensureInitialized();
    WindowOptions windowOptions = const WindowOptions(
      size: Size(1280, 720),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.normal,
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  // Initialize services
  final storage = LocalStorageService();
  await storage.init();

  final wordService = WordDatasetService();
  await wordService.init();

  // Initialize auth controller
  Get.put(AuthController(), permanent: true);

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp>
    with WidgetsBindingObserver, WindowListener {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Setup desktop window listener
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      windowManager.addListener(this);
      _initWindowCloseHandler();
    }

    _determineInitialRoute();
  }

  Future<void> _initWindowCloseHandler() async {
    await windowManager.setPreventClose(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  @override
  void onWindowClose() async {
    bool isPreventClose = await windowManager.isPreventClose();
    if (isPreventClose) {
      Get.dialog(
        Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 40,
          ),
          child: Container(
            width: 480,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF2B2B2B), // Matches design background
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF3C3C3C), width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header (Title + Close Button)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: Text(
                        'Are you about to leave the app?',
                        style: TextStyle(
                          color: Color(0xFFEF5350), // Red color
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => Get.back(),
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding: EdgeInsets.all(4.0),
                        child: Icon(Icons.close, color: Colors.grey, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Content
                const Text(
                  'Would you like to keep your projects for later, or delete everything now so no one else can see them?',
                  style: TextStyle(
                    color: Color(0xFFB0BEC5), // Light grey text
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),

                // Actions
                Row(
                  children: [
                    const Spacer(),
                    // Delete Button
                    TextButton(
                      onPressed: () async {
                        Get.back(); // Close dialog
                        final storage = LocalStorageService();
                        await storage.deleteAllProjects();
                        await windowManager.destroy(); // Close app
                      },
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFEF5350), // Red bg
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Keep Button
                    TextButton(
                      onPressed: () async {
                        Get.back(); // Close dialog
                        await windowManager.destroy(); // Close app
                      },
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(
                          0xFF3C3C3C,
                        ), // Dark grey bg
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: Color(0xFF505050)),
                        ),
                      ),
                      child: const Text(
                        'Keep',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        barrierDismissible: true,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final authController = AuthController.to;

    if (state == AppLifecycleState.paused) {
      // App going to background
      authController.lockApp();
    } else if (state == AppLifecycleState.resumed) {
      // App coming to foreground
      authController.checkAuthRequired();

      // Navigate to lock screen if needed
      if (authController.isLocked.value) {
        Get.offAllNamed(Routes.LOCK_SCREEN);
      }
    }
  }

  Future<void> _determineInitialRoute() async {
    // Wait for first frame to complete before navigating
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final authController = AuthController.to;

      // Check if setup is required
      final setupRequired = await authController.isSetupRequired();

      if (setupRequired) {
        // First time - show setup
        Get.offAllNamed(Routes.AUTH_SETUP);
      } else if (authController.authSettings.value.isAuthEnabled) {
        // Auth enabled - show lock screen
        Get.offAllNamed(Routes.LOCK_SCREEN);
      } else {
        // No auth - go to home
        Get.offAllNamed(Routes.HOME);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'DecoyPhrase Mobile',
      theme: AppTheme.darkTheme,
      initialRoute:
          Routes.AUTH_SETUP, // Will be overridden by _determineInitialRoute
      getPages: AppPages.routes,
      debugShowCheckedModeBanner: false,
    );
  }
}
