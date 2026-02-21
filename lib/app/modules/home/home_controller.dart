import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/terminal_button.dart';
import '../../data/providers/local_storage_service.dart';
import '../../data/models/mapping_project_model.dart';
import '../auth/auth_controller.dart';
import '../mapping_maker/mapping_maker_controller.dart';

class HomeController extends GetxController {
  final LocalStorageService _storage = LocalStorageService();

  // Observable list of projects
  final projects = <MappingProject>[].obs;
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    _initStorage();
  }

  Future<void> _initStorage() async {
    try {
      isLoading.value = true;
      await _storage.init();
      await loadProjects();
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to initialize storage: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Load all projects from storage
  Future<void> loadProjects() async {
    try {
      isLoading.value = true;
      final loadedProjects = await _storage.loadAllProjects();
      projects.value = loadedProjects;
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to load projects: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Create new project
  Future<void> createNewProject(String name) async {
    try {
      final project = MappingProject(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
      );

      await _storage.saveProject(project);
      await _storage.setCurrentProjectId(project.id);
      await loadProjects();

      await loadProjects();

      // Force delete previous controller to ensure fresh init
      if (Get.isRegistered<MappingMakerController>()) {
        Get.delete<MappingMakerController>();
      }

      Get.toNamed('/mapping-maker', arguments: project.id);
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to create project: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  /// Open existing project
  Future<void> openProject(String projectId) async {
    try {
      await _storage.setCurrentProjectId(projectId);
      await _storage.setCurrentProjectId(projectId);

      // Force delete previous controller to ensure fresh init
      if (Get.isRegistered<MappingMakerController>()) {
        Get.delete<MappingMakerController>();
      }

      Get.toNamed('/mapping-maker', arguments: projectId);
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to open project: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  /// Delete project
  Future<void> deleteProject(String projectId) async {
    try {
      // Close any open confirmation dialog first
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      await _storage.deleteProject(projectId);
      await loadProjects();

      // Force delete MappingMakerController to prevent stale state if we were just there
      if (Get.isRegistered<MappingMakerController>()) {
        Get.delete<MappingMakerController>();
      }

      Get.snackbar(
        'Success',
        'Project deleted',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.success,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to delete project: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  // --- Dialog Methods ---

  void showCreateProjectDialog() {
    if (Get.isDialogOpen ?? false) return;
    final TextEditingController nameController = TextEditingController();

    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Create New Project',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: TextField(
          controller: nameController,
          autofocus: true,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            labelText: 'Project Name',
            hintText: 'Enter project name',
            filled: true,
            fillColor: AppColors.inputBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TerminalButton(
            label: 'Create',
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                Get.back();
                createNewProject(name);
              }
            },
          ),
        ],
      ),
    );
  }

  void confirmDelete(String projectId, String projectName) {
    if (Get.isDialogOpen ?? false) return;
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Delete Project',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Are you sure you want to delete "$projectName"?',
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TerminalButton(
            label: 'Delete',
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            onPressed: () {
              deleteProject(projectId);
            },
          ),
        ],
      ),
    );
  }

  void showSettingsDialog() {
    if (Get.isDialogOpen ?? false) return;
    // Get auth controller to check current status
    final authController = Get.find<AuthController>();

    Get.dialog(
      Obx(() {
        final authSettings = authController.authSettings.value;
        final isAuthEnabled = authSettings.isAuthEnabled;
        final isBiometricEnabled = authSettings.isBiometricEnabled;
        final isPinEnabled = authSettings.isPinEnabled;

        String authStatus = 'Not enabled';
        if (isAuthEnabled) {
          if (isBiometricEnabled && isPinEnabled) {
            authStatus = 'Biometric & PIN enabled';
          } else if (isBiometricEnabled) {
            authStatus = 'Biometric enabled';
          } else if (isPinEnabled) {
            authStatus = 'PIN enabled';
          }
        }

        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Settings',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Security',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              // Current status
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.inputBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: isAuthEnabled ? AppColors.success : AppColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isAuthEnabled ? Icons.lock : Icons.lock_open,
                      size: 20,
                      color: isAuthEnabled
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Authentication Status',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            authStatus,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isAuthEnabled
                                  ? AppColors.success
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Setup/Change Authentication
              if (!isAuthEnabled)
                _buildSettingsTile(
                  icon: Icons.lock_outline,
                  title: 'Setup Authentication',
                  subtitle: 'Enable biometric or PIN protection',
                  onTap: () {
                    Get.back();
                    Get.toNamed('/auth-setup');
                  },
                )
              else ...[
                _buildSettingsTile(
                  icon: Icons.edit_outlined,
                  title: 'Change Authentication',
                  subtitle: 'Modify biometric or PIN settings',
                  onTap: () {
                    Get.back();
                    Get.toNamed('/auth-setup');
                  },
                ),
                const SizedBox(height: 8),
                _buildSettingsTile(
                  icon: Icons.lock_open_outlined,
                  title: 'Disable Authentication',
                  subtitle: 'Remove security protection',
                  onTap: () {
                    Get.back();
                    _confirmDisableAuth();
                  },
                ),
              ],
              const Divider(height: 24),
              const Text(
                'About',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              _buildSettingsTile(
                icon: Icons.info_outline,
                title: 'Version',
                subtitle: '2.0.8',
                onTap: null,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Get.back(), child: const Text('Close')),
          ],
        );
      }),
    );
  }

  void _confirmDisableAuth() {
    if (Get.isDialogOpen ?? false) return;
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Disable Authentication',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: const Text(
          'Are you sure you want to disable authentication? Your app will no longer be protected.',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TerminalButton(
            label: 'Disable',
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            onPressed: () async {
              final authController = Get.find<AuthController>();
              await authController.disableAuth();
              Get.back();
              Get.snackbar(
                'Success',
                'Authentication disabled',
                snackPosition: SnackPosition.BOTTOM,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.inputBg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(icon, size: 20, color: AppColors.accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
