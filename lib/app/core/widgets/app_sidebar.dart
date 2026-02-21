import 'package:decoyphrase_app/gen/assets.gen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_colors.dart';
import '../../modules/mapping_maker/mapping_maker_controller.dart';
import '../../modules/text_generator/text_generator_controller.dart';

/// Sidebar navigation component
class AppSidebar extends StatelessWidget {
  const AppSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            _buildHeader(),
            const Divider(height: 1),

            // Navigation items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _buildNavItem(
                    icon: Icons.home_outlined,
                    label: 'Home',
                    route: '/home',
                  ),
                  _buildNavItem(
                    icon: Icons.edit_note_outlined,
                    label: 'Mapping Maker',
                    route: '/mapping-maker',
                  ),
                  _buildNavItem(
                    icon: Icons.transform_outlined,
                    label: 'Text Generator',
                    route: '/text-generator',
                  ),
                ],
              ),
            ),

            // Footer
            const Divider(height: 1),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.inputBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: Assets.icons.icon.svg(),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'DecoyPhrase',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'v2.0.8',
            style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required String route,
  }) {
    final currentRoute = Get.currentRoute;
    final isActive = currentRoute == route;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isActive ? AppColors.selected : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () {
            debugPrint('Navigating to: $route');

            // BUG FIX #006-REG: Force refresh of Mapping Maker when navigating via sidebar
            // This prevents stale data if the project was modified/deleted elsewhere
            if (route == '/mapping-maker') {
              if (Get.isRegistered<MappingMakerController>()) {
                Get.find<MappingMakerController>()
                    .saveProject(); // Auto-save before refresh
                Get.delete<MappingMakerController>();
              }
            } else if (route == '/text-generator') {
              if (Get.isRegistered<MappingMakerController>()) {
                Get.find<MappingMakerController>()
                    .saveProject(); // Auto-save before switching
              }
              if (Get.isRegistered<TextGeneratorController>()) {
                Get.delete<TextGeneratorController>();
              }
            } else if (route == '/home') {
              if (Get.isRegistered<MappingMakerController>()) {
                Get.find<MappingMakerController>()
                    .saveProject(); // Auto-save before going home
              }
            }

            Get.toNamed(route);
            // Close drawer on mobile if it's open
            if (Scaffold.maybeOf(Get.context!) != null) {
              if (Scaffold.of(Get.context!).hasDrawer) {
                Navigator.of(Get.context!).pop();
              }
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isActive ? AppColors.accent : AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: isActive ? AppColors.accent : AppColors.textPrimary,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Offline Mode',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.success.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'All data stored locally',
            style: TextStyle(fontSize: 9, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
