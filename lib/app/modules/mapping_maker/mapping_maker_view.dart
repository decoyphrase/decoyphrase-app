import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../core/widgets/app_sidebar.dart';
import '../../core/widgets/terminal_button.dart';
import '../../core/widgets/terminal_text_field.dart';
import '../../core/widgets/bulk_decoy_editor.dart';
import '../../core/utils/responsive_helper.dart';
import '../../data/models/mapping_pair_model.dart';
import '../../data/models/mapping_project_model.dart';
import '../../data/models/mapping_segment_model.dart';
import '../auth/auth_controller.dart';
import '../../utils/ascii_helper.dart';
import 'mapping_maker_controller.dart';

class MappingMakerView extends GetView<MappingMakerController> {
  const MappingMakerView({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      title: 'Mapping Maker',
      sidebar: const AppSidebar(),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Obx(
              () => Text(
                controller.currentProject.value?.name ?? 'Mapping Maker',
              ),
            ),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                onPressed: _showSettingsDialog,
                tooltip: 'Settings',
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TerminalButton(
                  label: 'Save',
                  icon: Icons.save,
                  onPressed: () {
                    controller.saveProject();
                    Get.snackbar(
                      'Success',
                      'Project saved',
                      snackPosition: SnackPosition.BOTTOM,
                      duration: const Duration(seconds: 2),
                    );
                  },
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              _buildBreadcrumbNav(),
              const Divider(height: 1),
              Expanded(child: _buildStepContent(context)),
            ],
          ),
        ),
        Obx(
          () => controller.isAutoFilling.value
              ? _buildProgressOverlay()
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  // ================================================================
  // BREADCRUMB NAVIGATION
  // ================================================================

  Widget _buildBreadcrumbNav() {
    return Obx(() {
      final step = controller.currentStep.value;
      return Container(
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            _buildBreadcrumbItem('ASCII TEXT', 0, step),
            _buildBreadcrumbChevron(),
            _buildBreadcrumbItem('Draft Mapping', 1, step),
            _buildBreadcrumbChevron(),
            _buildBreadcrumbItem('Final Mapping', 2, step),
          ],
        ),
      );
    });
  }

  Widget _buildBreadcrumbItem(String label, int step, int activeStep) {
    final isActive = step == activeStep;
    return InkWell(
      onTap: () => controller.goToStep(step),
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: isActive ? AppColors.accent : AppColors.textSecondary,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  Widget _buildBreadcrumbChevron() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Icon(
        Icons.chevron_right,
        size: 18,
        color: AppColors.textSecondary,
      ),
    );
  }

  // ================================================================
  // STEP CONTENT (Conditional — only builds active step)
  // ================================================================

  Widget _buildStepContent(BuildContext context) {
    return Obx(() {
      final step = controller.currentStep.value;
      switch (step) {
        case 0:
          return _buildAsciiTextStep();
        case 1:
          return _buildDraftMappingStep(context);
        case 2:
          return _buildFinalMappingStep(context);
        default:
          return _buildAsciiTextStep();
      }
    });
  }

  // ================================================================
  // STEP 0: ASCII TEXT INPUT
  // ================================================================

  Widget _buildAsciiTextStep() {
    return Obx(() {
      final project = controller.currentProject.value;
      if (project == null) {
        return const Center(
          child: Text(
            'No project loaded',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        );
      }

      return Stack(
        children: [
          // Use ListView.builder for lazy rendering of segment cards
          ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            itemCount: project.segments.length + 1, // +1 for add button
            itemBuilder: (context, index) {
              if (index == project.segments.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Center(
                    child: TerminalButton(
                      label: 'Add New ASCII TEXT',
                      icon: Icons.add,
                      isOutlined: true,
                      onPressed: controller.addSegment,
                    ),
                  ),
                );
              }
              return Padding(
                padding: EdgeInsets.only(top: index > 0 ? 16 : 0),
                child: _buildAsciiSegmentCard(index),
              );
            },
          ),

          // Fixed "Generate All" button
          Positioned(
            bottom: 16,
            right: 16,
            child: FloatingActionButton.extended(
              onPressed: controller.generateAllDraftMappings,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Generate All Draft Mapping'),
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.accent,
            ),
          ),
        ],
      );
    });
  }

  Widget _buildAsciiSegmentCard(int segIndex) {
    return Obx(() {
      final project = controller.currentProject.value;
      if (project == null || segIndex >= project.segments.length) {
        return const SizedBox.shrink();
      }
      final seg = project.segments[segIndex];

      // Get the controller for this segment
      final textCtrl = segIndex < controller.segmentControllers.length
          ? controller.segmentControllers[segIndex]
          : null;

      return Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.inputBg,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'ASCII TEXT ${segIndex + 1}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  if (project.segments.length > 1)
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => _confirmRemoveSegment(segIndex),
                      tooltip: 'Remove segment',
                    ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Input field
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (textCtrl != null)
                    TerminalTextField(
                      controller: textCtrl,
                      maxLines: 4,
                      hintText: 'Enter your ASCII text...',
                      onChanged: (text) {
                        controller.switchSegment(segIndex);
                        controller.onAsciiTextChanged(text);
                      },
                    ),
                  const SizedBox(height: 12),

                  // Details row
                  _buildSegmentDetailsRow(seg),

                  const SizedBox(height: 12),

                  // Generate button
                  TerminalButton(
                    label: 'Generate Draft Mapping',
                    icon: Icons.auto_awesome,
                    backgroundColor: AppColors.background,
                    onPressed: () {
                      controller.switchSegment(segIndex);
                      controller.generateDraftMapping();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSegmentDetailsRow(MappingSegment seg) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _buildStatChip('Total Char', '${seg.totalCharacters}'),
          _buildStatDivider(),
          _buildStatChip('Symbols', '${seg.totalSymbols}'),
          _buildStatDivider(),
          _buildStatChip('Words', '${seg.totalWords}'),
          _buildStatDivider(),
          _buildStatChip('Max Freq', '${seg.maxFrequency}'),
          _buildStatDivider(),
          _buildStatChip(
            'Final Slots',
            '${seg.finalMappings.length}',
            valueColor: seg.finalMappings.length == 1045
                ? AppColors.success
                : AppColors.accent,
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(
    String label,
    String value, {
    Color valueColor = AppColors.accent,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(
      width: 1,
      height: 24,
      color: AppColors.border,
      margin: const EdgeInsets.symmetric(horizontal: 4),
    );
  }

  // ================================================================
  // STEP 1: DRAFT MAPPING
  // ================================================================

  Widget _buildDraftMappingStep(BuildContext context) {
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return Obx(() {
      final project = controller.currentProject.value;
      if (project == null) return const SizedBox.shrink();

      // Use ListView.builder for lazy rendering of segment cards
      return Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: project.segments.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: EdgeInsets.only(top: index > 0 ? 24 : 0),
                  child: _buildDraftMappingCard(index, isDesktop),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildAllDecoyPreview(),
          ),
        ],
      );
    });
  }

  Widget _buildDraftMappingCard(int segIndex, bool isDesktop) {
    return Obx(() {
      final project = controller.currentProject.value;
      if (project == null || segIndex >= project.segments.length) {
        return const SizedBox.shrink();
      }
      final seg = project.segments[segIndex];
      final draftMappings = seg.draftMappings;
      final filledCount = draftMappings
          .where((m) => m.decoyPhrase.isNotEmpty)
          .length;

      return Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.inputBg,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Draft Mapping ${segIndex + 1}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  Text(
                    'Filled: $filledCount/${draftMappings.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Content
            Padding(
              padding: const EdgeInsets.all(12),
              child: isDesktop
                  ? _buildDraftCardDesktopLayout(segIndex, seg, draftMappings)
                  : _buildDraftCardMobileLayout(segIndex, seg, draftMappings),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildDraftCardDesktopLayout(
    int segIndex,
    MappingSegment seg,
    List<MappingPair> draftMappings,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left: Draft table
        Expanded(flex: 2, child: _buildMappingTable(segIndex, draftMappings)),
        const SizedBox(width: 12),
        // Center: Bulk editor
        Expanded(
          flex: 2,
          child: _buildSegmentBulkEditor(segIndex, seg, isDraft: true),
        ),
        const SizedBox(width: 12),
        // Right: Per-segment preview
        Expanded(flex: 1, child: _buildSegmentDecoyPreview(segIndex)),
      ],
    );
  }

  Widget _buildDraftCardMobileLayout(
    int segIndex,
    MappingSegment seg,
    List<MappingPair> draftMappings,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMappingTable(segIndex, draftMappings),
        const SizedBox(height: 12),
        _buildSegmentBulkEditor(segIndex, seg, isDraft: true),
        const SizedBox(height: 12),
        _buildSegmentDecoyPreview(segIndex),
      ],
    );
  }

  // ================================================================
  // STEP 2: FINAL MAPPING
  // ================================================================

  Widget _buildFinalMappingStep(BuildContext context) {
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return Obx(() {
      final project = controller.currentProject.value;
      if (project == null) return const SizedBox.shrink();

      if (isDesktop) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Main: Final mapping cards (lazy via ListView.builder)
            Expanded(
              flex: 3,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: project.segments.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsets.only(top: index > 0 ? 24 : 0),
                    child: _buildFinalMappingCard(index, isDesktop),
                  );
                },
              ),
            ),
            const VerticalDivider(width: 1),
            // Sidebar: Aggregate stats
            SizedBox(
              width: 260,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: _buildAggregateStatsPanel(),
              ),
            ),
          ],
        );
      }

      // Mobile: stacked (lazy via ListView.builder)
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: project.segments.length + 1, // +1 for stats
        itemBuilder: (context, index) {
          if (index == project.segments.length) {
            return Padding(
              padding: const EdgeInsets.only(top: 24),
              child: _buildAggregateStatsPanel(),
            );
          }
          return Padding(
            padding: EdgeInsets.only(top: index > 0 ? 24 : 0),
            child: _buildFinalMappingCard(index, isDesktop),
          );
        },
      );
    });
  }

  Widget _buildFinalMappingCard(int segIndex, bool isDesktop) {
    return Obx(() {
      final project = controller.currentProject.value;
      if (project == null || segIndex >= project.segments.length) {
        return const SizedBox.shrink();
      }
      final seg = project.segments[segIndex];
      final finalMappings = seg.finalMappings;

      return Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.inputBg,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Final Mapping ${segIndex + 1}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  Text(
                    'Filled: ${seg.filledFinalMappingsCount}/${finalMappings.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Content
            Padding(
              padding: const EdgeInsets.all(12),
              child: isDesktop
                  ? _buildFinalCardDesktopLayout(segIndex, seg, finalMappings)
                  : _buildFinalCardMobileLayout(segIndex, seg, finalMappings),
            ),

            // Footer: actions
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '* Character mapping is case-sensitive (a ≠ A).',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.sync,
                      size: 18,
                      color: AppColors.accent,
                    ),
                    onPressed: () {
                      controller.switchSegment(segIndex);
                      controller.manualSync();
                    },
                    tooltip: 'Sync Draft to Final',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(
                      Icons.download,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: controller.exportMappingJson,
                    tooltip: 'Export JSON',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 12),
                  TerminalButton(
                    label: 'Auto Fill',
                    icon: Icons.auto_fix_high,
                    backgroundColor: AppColors.background,
                    onPressed: () {
                      controller.switchSegment(segIndex);
                      _showAutoFillDialog(Get.context!);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildFinalCardDesktopLayout(
    int segIndex,
    MappingSegment seg,
    List<MappingPair> finalMappings,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: _buildMappingTable(segIndex, finalMappings, isFinal: true),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: _buildSegmentBulkEditor(segIndex, seg, isDraft: false),
        ),
      ],
    );
  }

  Widget _buildFinalCardMobileLayout(
    int segIndex,
    MappingSegment seg,
    List<MappingPair> finalMappings,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMappingTable(segIndex, finalMappings, isFinal: true),
        const SizedBox(height: 12),
        _buildSegmentBulkEditor(segIndex, seg, isDraft: false),
      ],
    );
  }

  // ================================================================
  // SHARED: MAPPING TABLE
  // ================================================================

  Widget _buildMappingTable(
    int segIndex,
    List<MappingPair> mappings, {
    bool isFinal = false,
  }) {
    if (mappings.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.inputBg,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'No mappings generated yet',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final columnLabel = isFinal ? 'Final Decoy' : 'Decoy';

    return Container(
      height: 300,
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Table header
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
            child: Row(
              children: [
                const SizedBox(
                  width: 36,
                  child: Text(
                    'No',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(
                  width: 60,
                  child: Text(
                    'ASCII',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    columnLabel,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Table body
          Expanded(
            child: ListView.separated(
              itemCount: mappings.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final entry = mappings[index];
                return _MappingItem(
                  key: ValueKey('${isFinal ? "f" : "d"}_${segIndex}_$index'),
                  index: index,
                  entry: entry,
                  onChanged: (value) {
                    controller.switchSegment(segIndex);
                    controller.updateMapping(index, value, isFinal: isFinal);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // SHARED: PER-SEGMENT BULK EDITOR
  // ================================================================

  Widget _buildSegmentBulkEditor(
    int segIndex,
    MappingSegment seg, {
    required bool isDraft,
  }) {
    final mappings = isDraft ? seg.draftMappings : seg.finalMappings;
    final expectedCount = mappings.length;
    final initialValue = mappings
        .take(isDraft ? expectedCount : 50)
        .map((m) => m.decoyPhrase)
        .join('\n');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'STATUS:',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              'Filled: ${mappings.where((m) => m.decoyPhrase.isNotEmpty).length} / $expectedCount',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        BulkDecoyEditor(
          initialValue: initialValue,
          expectedCount: expectedCount,
          onApply: (text) {
            controller.switchSegment(segIndex);
            controller.bulkEditTarget.value = isDraft ? 'Draft' : 'Final';
            controller.applyBulkDecoys(text);
          },
          onClear: () {
            controller.switchSegment(segIndex);
            controller.bulkEditTarget.value = isDraft ? 'Draft' : 'Final';
            controller.clearBulkDecoys();
          },
        ),
      ],
    );
  }

  // ================================================================
  // SHARED: PER-SEGMENT DECOY PREVIEW
  // ================================================================

  Widget _buildSegmentDecoyPreview(int segIndex) {
    return Obx(() {
      // Force reactivity
      controller.currentProject.value;

      return FutureBuilder<String>(
        future: controller.generateSegmentPreview(segIndex),
        initialData: '',
        builder: (context, snapshot) {
          final preview = snapshot.data ?? '';
          final isLoading = snapshot.connectionState == ConnectionState.waiting;

          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.inputBg,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Decoy Preview',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    if (isLoading) ...[
                      const SizedBox(width: 8),
                      const SizedBox(
                        width: 10,
                        height: 10,
                        child: CircularProgressIndicator(strokeWidth: 1.5),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                SelectableText(
                  preview.isEmpty
                      ? (isLoading ? 'Calculating...' : '[No mappings]')
                      : preview,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textPrimary,
                    height: 1.5,
                    fontFamily: 'Monospace',
                  ),
                ),
              ],
            ),
          );
        },
      );
    });
  }

  // ================================================================
  // ALL DECOY PREVIEW (Step 1 footer)
  // ================================================================

  Widget _buildAllDecoyPreview() {
    return Obx(() {
      final text = controller.decoyPreviewText.value;
      final project = controller.currentProject.value;
      if (project == null || project.segments.isEmpty) {
        return const SizedBox.shrink();
      }

      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.inputBg,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: const Text(
                      'All Decoy Preview',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildSmallModeButton(
                          label: 'PARAGRAPH',
                          isSelected: controller.isPreviewParagraph.value,
                          onTap: () =>
                              controller.isPreviewParagraph.value = true,
                        ),
                        _buildSmallModeButton(
                          label: 'LINE-BY-LINE',
                          isSelected: !controller.isPreviewParagraph.value,
                          onTap: () =>
                              controller.isPreviewParagraph.value = false,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.download, size: 16),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: controller.exportDecoyText,
                    tooltip: 'Download as .txt',
                    color: AppColors.accent,
                  ),
                ],
              ),
            ),

            // Preview body
            Padding(
              padding: const EdgeInsets.all(16),
              child: controller.isPreviewParagraph.value
                  ? SelectableText(
                      text.isEmpty ? '[No preview available]' : text,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                        height: 1.6,
                        fontFamily: 'Monospace',
                      ),
                    )
                  : _buildLineByLinePreview(project),
            ),
          ],
        ),
      );
    });
  }

  // ================================================================
  // AGGREGATE STATS PANEL (Step 2 sidebar)
  // ================================================================

  Widget _buildAggregateStatsPanel() {
    return Obx(() {
      final project = controller.currentProject.value;
      if (project == null || project.segments.isEmpty) {
        return const SizedBox.shrink();
      }

      final isReady = project.isReady;

      return Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isReady ? AppColors.success : AppColors.border,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'All Final Mapping',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 16),
            _buildAggRow('Project', project.name),
            _buildAggRow('Total Items', '${project.totalSlots}'),
            _buildAggRow('Filled Slots', '${project.totalFilledSlots}'),
            _buildAggRow('Total Mapping', '${project.segments.length}'),
            _buildAggRow(
              'Status',
              isReady ? 'Ready' : 'Incomplete',
              valueColor: isReady ? AppColors.success : AppColors.warning,
            ),
            const SizedBox(height: 16),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: project.filledPercentage,
                backgroundColor: AppColors.inputBg,
                color: isReady ? AppColors.success : AppColors.accent,
                minHeight: 4,
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            TerminalButton(
              label: 'Download All Final Mapping',
              icon: Icons.download,
              onPressed: controller.exportMappingJson,
              backgroundColor: AppColors.background,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildAggRow(
    String label,
    String value, {
    Color valueColor = AppColors.accent,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        spacing: 8,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // PROGRESS OVERLAY
  // ================================================================

  Widget _buildProgressOverlay() {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'AUTO FILLING...',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => LinearProgressIndicator(
                  value: controller.autoFillProgress.value,
                  backgroundColor: AppColors.inputBg,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 12),
              Obx(
                () => Text(
                  controller.autoFillMessage.value,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================================================================
  // DIALOGS
  // ================================================================

  void _confirmRemoveSegment(int index) {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Remove Segment',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Remove ASCII TEXT ${index + 1} and all its mappings?',
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Get.back();
              controller.removeSegment(index);
            },
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog() {
    if (Get.isDialogOpen ?? false) return;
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
                title: 'Data Privacy',
                subtitle: 'All data is stored locally on your device',
                onTap: () {},
              ),
              const SizedBox(height: 8),
              _buildSettingsTile(
                icon: Icons.code_outlined,
                title: 'App Version',
                subtitle: 'v2.0.8',
                onTap: () {},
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
    final authController = Get.find<AuthController>();
    Get.dialog(
      AlertDialog(
        title: const Text(
          'Disable Authentication',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: const Text(
          'Are you sure you want to disable authentication? Your data will not be protected.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Get.back();
              await authController.disableAuth();
            },
            child: const Text('Disable', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  void _showAutoFillDialog(BuildContext context) {
    if (Get.isDialogOpen ?? false) return;
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Auto Fill Slots',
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
              'The generator processes auto-fill in small batches to prevent device freezes. You can run it again manually until all fields are filled.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            const Text(
              'How many decoy entries would you like to generate?',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Obx(
              () => Column(
                children: [50, 100, 150].map((size) {
                  final isSelected = controller.autoFillBatchSize.value == size;
                  return InkWell(
                    onTap: () => controller.autoFillBatchSize.value = size,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            size: 20,
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '$size entries',
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Select generator mode:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            _buildAutoFillOption(
              icon: Icons.text_fields,
              label: 'Random Words (Default)',
              onTap: () {
                Get.back();
                controller.autoFillSlots(mode: 0);
              },
            ),
            _buildAutoFillOption(
              icon: Icons.looks_one,
              label: 'Random 1 Char',
              onTap: () {
                Get.back();
                controller.autoFillSlots(mode: 1);
              },
            ),
            _buildAutoFillOption(
              icon: Icons.looks_two,
              label: 'Random 2 Chars',
              onTap: () {
                Get.back();
                controller.autoFillSlots(mode: 2);
              },
            ),
            _buildAutoFillOption(
              icon: Icons.looks_3,
              label: 'Random 3 Chars',
              onTap: () {
                Get.back();
                controller.autoFillSlots(mode: 3);
              },
            ),
            _buildAutoFillOption(
              icon: Icons.looks_4,
              label: 'Random 4 Chars',
              onTap: () {
                Get.back();
                controller.autoFillSlots(mode: 4);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoFillOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.accent),
            const SizedBox(width: 12),
            Text(label),
          ],
        ),
      ),
    );
  }

  Widget _buildLineByLinePreview(MappingProject project) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 100),
      child: ListView.builder(
        itemCount: project.segments.length,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SEGMENT ${index + 1}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                FutureBuilder<String>(
                  future: controller.generateSegmentPreview(index),
                  builder: (context, snapshot) {
                    final text = snapshot.data ?? '...';
                    return SelectableText(
                      text.isEmpty ? '[No mappings]' : text,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textPrimary,
                        height: 1.5,
                        fontFamily: 'Monospace',
                      ),
                    );
                  },
                ),
                if (index < project.segments.length - 1)
                  const Divider(height: 24, thickness: 0.5),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSmallModeButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent.withValues(alpha: 0.1) : null,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: isSelected ? AppColors.accent : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ================================================================
// _MappingItem (stateful for text controller lifecycle)
// ================================================================

class _MappingItem extends StatefulWidget {
  final int index;
  final MappingPair entry;
  final ValueChanged<String> onChanged;

  const _MappingItem({
    super.key,
    required this.index,
    required this.entry,
    required this.onChanged,
  });

  @override
  State<_MappingItem> createState() => _MappingItemState();
}

class _MappingItemState extends State<_MappingItem> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.entry.decoyPhrase);
  }

  @override
  void didUpdateWidget(covariant _MappingItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entry.decoyPhrase != _controller.text) {
      _controller.text = widget.entry.decoyPhrase;
      _controller.selection = TextSelection.collapsed(
        offset: widget.entry.decoyPhrase.length,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              '${widget.index + 1}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          SizedBox(
            width: 60,
            child: Text(
              AsciiHelper.getCharDisplayName(widget.entry.asciiChar),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.accent,
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textPrimary,
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                border: OutlineInputBorder(),
              ),
              onChanged: widget.onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
