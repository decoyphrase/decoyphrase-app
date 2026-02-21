import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../core/widgets/app_sidebar.dart';
import '../../core/widgets/terminal_button.dart';
import '../../core/widgets/terminal_text_field.dart';
import '../../core/widgets/file_upload_zone.dart';
import '../../core/utils/responsive_helper.dart';
import 'text_generator_controller.dart';

class TextGeneratorView extends GetView<TextGeneratorController> {
  const TextGeneratorView({super.key});

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      title: 'Text Generator',
      sidebar: const AppSidebar(),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Text Generator'),
        automaticallyImplyLeading: false,
        actions: [_buildModeToggleAction(), const SizedBox(width: 8)],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!controller.isMappingReady.value) {
          return _buildMappingNotReady();
        }

        return ResponsiveHelper.isDesktop(context)
            ? _buildDesktopLayout(context)
            : _buildMobileLayout(context);
      }),
    );
  }

  Widget _buildMappingNotReady() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 64,
              color: AppColors.warning,
            ),
            const SizedBox(height: 24),
            const Text(
              'Mapping Not Ready',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Please complete the mapping in Mapping Maker first,\nor upload a mapping file below.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 32),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: FileUploadZone(
                onFileSelected: controller.loadMappingFromFile,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    return Row(
      children: [
        // Left: Segments (Horizontal List)
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildProjectSelector(),
                    const SizedBox(height: 12),
                    _buildInputModeSelector(),
                  ],
                ),
              ),
              Obx(
                () => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: controller.isBulkEntry.value
                        ? _buildBulkEntry(context)
                        : _buildSegmentList(context),
                  ),
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        // Right: Mapping Preview & Upload
        Expanded(
          flex: 1,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: FileUploadZone(
                          onFileSelected: controller.loadMappingFromFile,
                          title: 'Update Mapping',
                          subtitle: 'Upload new mapping file',
                        ),
                      ),
                      const Divider(height: 32),
                      _buildMappingPreview(),
                      const Divider(height: 32),
                      _buildFileNameDisplay(),
                      const SizedBox(height: 16),
                      _buildMappingTable(),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(16),
                child: _buildConvertButton(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              _buildProjectSelector(),
              const SizedBox(height: 12),
              _buildInputModeSelector(),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Obx(
                  () => controller.isBulkEntry.value
                      ? _buildBulkEntry(context)
                      : _buildSegmentList(context),
                ),
                const SizedBox(height: 24),
                _buildConvertButton(),
                const SizedBox(height: 32),
                const Divider(height: 1),
                const SizedBox(height: 32),
                FileUploadZone(
                  onFileSelected: controller.loadMappingFromFile,
                  title: 'Update Mapping',
                  subtitle: 'Upload new mapping file',
                ),
                const Divider(height: 32),
                _buildMappingPreview(),
                const Divider(height: 32),
                _buildFileNameDisplay(),
                const SizedBox(height: 16),
                _buildMappingTable(),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentList(BuildContext context) {
    return Obx(() {
      final validControllers = controller.inputControllers;
      if (validControllers.isEmpty) return const SizedBox.shrink();

      return ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        shrinkWrap: true,
        physics: BouncingScrollPhysics(),
        itemCount: validControllers.length,
        separatorBuilder: (context, index) => SizedBox(height: 16),
        itemBuilder: (context, index) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SEGMENT ${index + 1}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.0,
                  ),
                ),
                const Divider(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 24,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Input Section
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Obx(
                                () => _buildInputLabel(
                                  index,
                                  controller.isAsciiToDecoy.value,
                                ),
                              ),
                              _buildClipboardButtons(
                                onCut: () => controller.cutInput(index),
                                onCopy: () => controller.copyInput(index),
                                onPaste: () => controller.pasteInput(index),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Obx(
                            () => TerminalTextField(
                              controller: controller.inputControllers[index],
                              maxLines: 6,
                              hintText: controller.isAsciiToDecoy.value
                                  ? 'Enter ASCII text to convert...'
                                  : 'Enter decoy text to convert...',
                              errorText:
                                  controller.inputErrors.length > index &&
                                      controller.inputErrors[index].isNotEmpty
                                  ? controller.inputErrors[index]
                                  : null,
                              onChanged: (val) {
                                controller.syncSingleToBulk();
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Output Section
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Obx(
                                () => _buildInputLabel(
                                  index,
                                  !controller.isAsciiToDecoy.value,
                                ),
                              ),
                              _buildClipboardButtons(
                                onCut: () => controller.cutResult(index),
                                onCopy: () => controller.copyResult(index),
                                onPaste: () => controller.pasteResult(index),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Obx(() {
                            final result = controller.results[index];
                            final isProcessing =
                                controller.isProcessing.length > index &&
                                controller.isProcessing[index];

                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.inputBg,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AppColors.border),
                              ),
                              constraints: const BoxConstraints(minHeight: 135),
                              child: isProcessing
                                  ? const Center(
                                      child: CircularProgressIndicator(),
                                    )
                                  : SelectableText(
                                      result.isEmpty
                                          ? 'Result will appear here...'
                                          : result,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: result.isEmpty
                                            ? AppColors.textSecondary
                                            : AppColors.textPrimary,
                                        height: 1.5,
                                      ),
                                    ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    });
  }

  Widget _buildBulkEntry(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'BULK ENTRY',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 1.0,
                ),
              ),
              Obx(() {
                final total = controller.inputControllers.length;
                final filled = controller.filledSegmentsCount.value;
                return Text(
                  'Filled Segment : $filled/$total',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.accent,
                  ),
                );
              }),
            ],
          ),
          const Divider(height: 24),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              // spacing: 24, // Fix spacing if needed, some versions of Flutter don't support Row.spacing
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Obx(
                            () => Text(
                              controller.isAsciiToDecoy.value
                                  ? 'ASCII Text'
                                  : 'Decoy Text',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          _buildClipboardButtons(
                            onCut: controller.cutBulkInput,
                            onCopy: controller.copyBulkInput,
                            onPaste: controller.pasteBulkInput,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Obx(
                          () => TerminalTextField(
                            controller: controller.bulkInputController,
                            maxLines: null,
                            expands: true,
                            textAlignVertical: TextAlignVertical.top,
                            hintText: controller.isAsciiToDecoy.value
                                ? 'Enter bulk ASCII text to convert...'
                                : 'Enter bulk decoy text to convert...',
                            errorText: controller.bulkError.value.isNotEmpty
                                ? controller.bulkError.value
                                : null,
                            onChanged: controller.syncBulkToSingle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24), // Explicit spacing
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Obx(
                            () => Text(
                              controller.isAsciiToDecoy.value
                                  ? 'Decoy Text'
                                  : 'ASCII Text',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          _buildClipboardButtons(
                            onCut: controller.cutBulkResult,
                            onCopy: controller.copyBulkResult,
                            onPaste: () {}, // Paste not needed for result
                            showPaste: false,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Obx(() {
                          final results = controller.bulkResults;
                          final isProcessing =
                              controller.isBulkProcessing.value;

                          if (isProcessing) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          if (results.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.inputBg,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Text(
                                'Bulk result will appear here...',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            );
                          }

                          return ListView.separated(
                            itemCount: results.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final result = results[index];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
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
                                      _buildClipboardButtons(
                                        onCut: () => controller
                                            .cutBulkSegmentResult(index),
                                        onCopy: () => controller
                                            .copyBulkSegmentResult(index),
                                        onPaste: () {},
                                        showPaste: false,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.inputBg,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: SelectableText(
                                      result.isEmpty ? 'Empty' : result,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: result.isEmpty
                                            ? AppColors.textSecondary
                                            : AppColors.textPrimary,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConvertButton() {
    return TerminalButton(
      label: 'Generate Result',
      icon: Icons.auto_fix_high,
      onPressed: () => controller.convert(),
    );
  }

  Widget _buildProjectSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'PROJECT',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Obx(() {
            if (controller.projects.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'No projects found',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              );
            }

            return DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: controller.currentProject.value?.id,
                hint: const Text(
                  'Select Project',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                isExpanded: true,
                dropdownColor: AppColors.surface,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                ),
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: AppColors.accent,
                ),
                items: controller.projects.map((project) {
                  return DropdownMenuItem<String>(
                    value: project.id,
                    child: Text(
                      project.name,
                      style: TextStyle(
                        fontWeight:
                            project.id == controller.currentProject.value?.id
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: controller.switchProject,
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInputModeSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Text(
            'INPUT MODE',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Obx(
              () => DropdownButtonHideUnderline(
                child: DropdownButton<bool>(
                  value: controller.isBulkEntry.value,
                  dropdownColor: AppColors.surface,
                  isExpanded: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.accent,
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                  items: const [
                    DropdownMenuItem(value: false, child: Text('SINGLE ENTRY')),
                    DropdownMenuItem(value: true, child: Text('BULK ENTRY')),
                  ],
                  onChanged: (val) {
                    if (val != null) controller.isBulkEntry.value = val;
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeToggleAction() {
    return Obx(
      () => Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildModeButton(
              label: 'ASCII → Decoy',
              isSelected: controller.isAsciiToDecoy.value,
              onTap: () => controller.isAsciiToDecoy.value = true,
            ),
            _buildModeButton(
              label: 'Decoy → ASCII',
              isSelected: !controller.isAsciiToDecoy.value,
              onTap: () => controller.isAsciiToDecoy.value = false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent.withValues(alpha: 0.1) : null,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isSelected ? AppColors.accent : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildInputLabel(int index, bool isAscii) {
    final label = isAscii ? 'ASCII Text' : 'Decoy Text';
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildMappingPreview() {
    return Obx(() {
      final project = controller.currentProject.value;
      if (project == null) {
        return const SizedBox.shrink();
      }

      return Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CURRENT MAPPING',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            _buildInfoRow('Project', project.name),
            _buildInfoRow('Total Mapping', '${project.segments.length}'),
            _buildInfoRow('Total Items', '${project.totalSlots}'),
            _buildInfoRow('Filled Slots', '${project.totalFilledSlots}'),
            _buildInfoRow(
              'Status',
              controller.isMappingReady.value ? 'Ready' : 'Incomplete',
              valueColor: controller.isMappingReady.value
                  ? AppColors.success
                  : AppColors.warning,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: valueColor ?? AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClipboardButtons({
    required VoidCallback onCut,
    required VoidCallback onCopy,
    required VoidCallback onPaste,
    bool showPaste = true,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSmallButton(Icons.cut, 'Cut', onCut),
        _buildSmallButton(Icons.copy, 'Copy', onCopy),
        if (showPaste) _buildSmallButton(Icons.paste, 'Paste', onPaste),
      ],
    );
  }

  Widget _buildSmallButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, size: 14, color: AppColors.textSecondary),
        ),
      ),
    );
  }

  Widget _buildFileNameDisplay() {
    return Obx(() {
      final fileName = controller.uploadedFileName.value;
      if (fileName.isEmpty) return const SizedBox.shrink();
      return Row(
        spacing: 8,
        children: [
          Flexible(
            child: const Text(
              'File name: ',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          Flexible(
            child: Text(
              fileName,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.accent,
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildMappingTable() {
    return Obx(() {
      final project = controller.currentProject.value;
      if (project == null || controller.allActiveMappings.isEmpty) {
        return const SizedBox.shrink();
      }

      final filteredMappings = controller.allActiveMappings
          .where((m) => m.decoyPhrase.isNotEmpty)
          .toList();

      if (filteredMappings.isEmpty) {
        return const SizedBox.shrink();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MAPPING DATA',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 300,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(4),
              color: AppColors.surface,
            ),
            child: Column(
              children: [
                // Table Header
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.inputBg,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(3),
                      topRight: Radius.circular(3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 40,
                        child: Text(
                          'No',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          controller.isAsciiToDecoy.value ? 'ASCII' : 'Decoy',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          controller.isAsciiToDecoy.value ? 'Decoy' : 'ASCII',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                // Table Body
                Expanded(
                  child: ListView.builder(
                    itemCount: filteredMappings.length,
                    padding: EdgeInsets.zero,
                    itemBuilder: (context, index) {
                      final mapping = filteredMappings[index];
                      final isToDecoy = controller.isAsciiToDecoy.value;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: AppColors.border.withValues(alpha: 0.3),
                              width: 0.5,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 40,
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                isToDecoy
                                    ? mapping.asciiChar
                                    : mapping.decoyPhrase,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                isToDecoy
                                    ? mapping.decoyPhrase
                                    : mapping.asciiChar,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isToDecoy
                                      ? AppColors.accent
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}
