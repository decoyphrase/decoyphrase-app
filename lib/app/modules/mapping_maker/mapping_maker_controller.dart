import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:decoyphrase_app/app/core/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import '../../data/models/mapping_project_model.dart';
import '../../data/models/mapping_pair_model.dart';
import '../../data/models/mapping_segment_model.dart';
import '../../data/providers/local_storage_service.dart';
import '../../data/services/word_dataset_service.dart';
import '../../utils/ascii_helper.dart';
import '../../utils/validators.dart';

class MappingMakerController extends GetxController {
  final LocalStorageService _storage = LocalStorageService();
  final WordDatasetService _wordService = WordDatasetService();

  // Observables
  final currentProject = Rx<MappingProject?>(null);
  final isLoading = false.obs;
  final asciiError = ''.obs;
  final decoyPreviewText = ''.obs;
  final isPreviewParagraph = true.obs; // true = Paragraph, false = Line-by-line

  // Step navigation (0: ASCII, 1: Draft, 2: Final)
  final currentStep = 0.obs;

  // Multi-segment state
  final activeSegmentIndex = 0.obs;
  final segmentControllers = <TextEditingController>[].obs;

  // Auto-Fill Progress
  final isAutoFilling = false.obs;
  final autoFillProgress = 0.0.obs;
  final autoFillMessage = ''.obs;
  final autoFillBatchSize = 100.obs;

  // Bulk Edit Target
  final bulkEditTarget = 'Draft'.obs; // 'Draft' or 'Final'

  // Debounce timer for text input
  Timer? _debounce;

  // ========== Step Navigation ==========

  void goToStep(int step) {
    currentStep.value = step.clamp(0, 2);
  }

  // ========== Segment Helpers ==========

  /// Returns the currently active segment, or null
  MappingSegment? get activeSegment {
    final p = currentProject.value;
    if (p == null || p.segments.isEmpty) return null;
    final idx = activeSegmentIndex.value.clamp(0, p.segments.length - 1);
    return p.segments[idx];
  }

  /// Returns the TextEditingController for the active segment
  TextEditingController? get activeAsciiController {
    final idx = activeSegmentIndex.value;
    if (idx < segmentControllers.length) return segmentControllers[idx];
    return null;
  }

  /// Active segment's draft mappings
  List<MappingPair> get activeDraftMappings =>
      activeSegment?.draftMappings ?? [];

  /// Active segment's final mappings
  List<MappingPair> get activeFinalMappings =>
      activeSegment?.finalMappings ?? [];

  // ========== Lifecycle ==========

  @override
  void onInit() {
    super.onInit();
    _initController();
    ever(isPreviewParagraph, (_) => generatePreview());
  }

  @override
  void onClose() {
    for (final c in segmentControllers) {
      c.dispose();
    }
    segmentControllers.clear();
    _debounce?.cancel();
    super.onClose();
  }

  @override
  void onReady() {
    super.onReady();
    _validateCurrentProject();
  }

  Future<void> _validateCurrentProject() async {
    final project = currentProject.value;
    if (project != null) {
      final exists = await _storage.projectExists(project.id);
      if (!exists) {
        Get.snackbar(
          'Error',
          'Project no longer exists.',
          backgroundColor: Get.theme.colorScheme.error,
          colorText: Get.theme.colorScheme.onError,
        );
        _clearState();
        Get.offAllNamed('/home');
      }
    }
  }

  Future<void> _initController() async {
    try {
      isLoading.value = true;
      _clearState();
      await _storage.init();
      await _wordService.init();

      String? projectId = Get.arguments as String?;
      if (projectId == null) {
        projectId = await _storage.getCurrentProjectId();
        if (projectId != null) {
          final exists = await _storage.projectExists(projectId);
          if (!exists) {
            await _storage.clearCurrentProjectId();
            projectId = null;
          }
        }
      }

      if (projectId == null) {
        Get.snackbar(
          'Error',
          'No project selected. Please create or select a project.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Get.theme.colorScheme.error,
          colorText: Get.theme.colorScheme.onError,
        );
        Future.delayed(const Duration(milliseconds: 100), () {
          Get.offAllNamed('/home');
        });
        return;
      }

      await _storage.setCurrentProjectId(projectId);
      await loadProject(projectId);
    } catch (e) {
      Get.snackbar('Error', 'Failed to initialize: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void _clearState() {
    currentProject.value = null;
    asciiError.value = '';
    isLoading.value = false;
    activeSegmentIndex.value = 0;
    for (final c in segmentControllers) {
      c.dispose();
    }
    segmentControllers.clear();
    _debounce?.cancel();
  }

  // ========== Project Loading ==========

  Future<void> loadProject(String projectId) async {
    try {
      isLoading.value = true;
      final project = await _storage.loadProject(projectId);

      if (project != null) {
        // Ensure at least one segment exists
        if (project.segments.isEmpty) {
          project.segments.add(MappingSegment(index: 1));
        }

        currentProject.value = project;

        // Create text controllers for each segment
        _rebuildSegmentControllers(project);

        // Set active to first segment
        activeSegmentIndex.value = 0;

        // Calculate stats for the active segment
        final seg = activeSegment;
        if (seg != null && seg.asciiText.isNotEmpty) {
          _calculateStatsForSegment(activeSegmentIndex.value, seg.asciiText);
        }

        generatePreview();
      } else {
        Get.snackbar('Error', 'Project not found: $projectId');
        _clearState();
        Future.delayed(const Duration(seconds: 1), () {
          Get.offAllNamed('/home');
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load project: $e');
      _clearState();
    } finally {
      isLoading.value = false;
    }
  }

  void _rebuildSegmentControllers(MappingProject project) {
    for (final c in segmentControllers) {
      c.dispose();
    }
    segmentControllers.clear();

    for (final segment in project.segments) {
      segmentControllers.add(TextEditingController(text: segment.asciiText));
    }
  }

  // ========== Segment Management ==========

  void addSegment() {
    final project = currentProject.value;
    if (project == null) return;

    if (project.segments.length >= 20) {
      Get.snackbar(
        'Limit Reached',
        'Maximum 20 segments allowed.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    final newIndex = project.segments.length + 1;
    final newSegment = MappingSegment(index: newIndex);

    final updatedSegments = List<MappingSegment>.from(project.segments)
      ..add(newSegment);

    currentProject.value = project.copyWith(segments: updatedSegments);
    segmentControllers.add(TextEditingController());

    // Switch to the new segment
    activeSegmentIndex.value = updatedSegments.length - 1;
    saveProject();
  }

  void removeSegment(int index) {
    final project = currentProject.value;
    if (project == null) return;

    if (project.segments.length <= 1) {
      Get.snackbar(
        'Cannot Remove',
        'At least one segment is required.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (index < 0 || index >= project.segments.length) return;

    final updatedSegments = List<MappingSegment>.from(project.segments);
    updatedSegments.removeAt(index);

    // Re-index segments
    for (int i = 0; i < updatedSegments.length; i++) {
      updatedSegments[i] = updatedSegments[i].copyWith(index: i + 1);
    }

    // Dispose the removed controller
    if (index < segmentControllers.length) {
      segmentControllers[index].dispose();
      segmentControllers.removeAt(index);
    }

    // Adjust active index
    if (activeSegmentIndex.value >= updatedSegments.length) {
      activeSegmentIndex.value = updatedSegments.length - 1;
    }

    currentProject.value = project.copyWith(segments: updatedSegments);
    generatePreview();
    saveProject();
  }

  void switchSegment(int index) {
    final project = currentProject.value;
    if (project == null) return;
    if (index < 0 || index >= project.segments.length) return;

    activeSegmentIndex.value = index;
    asciiError.value = '';
  }

  // ========== Save ==========

  Future<void> saveProject() async {
    try {
      final project = currentProject.value;
      if (project == null) return;
      await _storage.saveProject(project);
    } catch (e) {
      Get.snackbar('Error', 'Failed to save project: $e');
    }
  }

  // ========== ASCII Text Input (Segment-Scoped) ==========

  void onAsciiTextChanged(String text) {
    _debounce?.cancel();
    final error = Validators.validateAsciiText(text);
    asciiError.value = error ?? '';

    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (isClosed) return;
      if (error == null) {
        _calculateStatsForSegment(activeSegmentIndex.value, text);
        saveProject();
      }
    });
  }

  void _calculateStatsForSegment(int segIndex, String text) {
    final project = currentProject.value;
    if (project == null || segIndex >= project.segments.length) return;

    final maxFreq = AsciiHelper.getMaxFrequency(text);
    final totalChars = text.length;
    final totalSymbols = AsciiHelper.countSymbols(text);
    final totalWords = AsciiHelper.countWords(text);

    final updatedSegments = List<MappingSegment>.from(project.segments);
    final oldSeg = updatedSegments[segIndex];
    final oldMaxFreq = oldSeg.maxFrequency;

    updatedSegments[segIndex] = oldSeg.copyWith(
      asciiText: text,
      maxFrequency: maxFreq,
      totalCharacters: totalChars,
      totalSymbols: totalSymbols,
      totalWords: totalWords,
    );

    currentProject.value = project.copyWith(segments: updatedSegments);

    // Re-generate final mapping if maxFreq changed or final is empty
    final seg = currentProject.value!.segments[segIndex];
    if (seg.finalMappings.isEmpty || oldMaxFreq != maxFreq) {
      generateFinalMapping();
    }
  }

  // ========== Draft Mapping (Segment-Scoped) ==========

  void generateDraftMapping() {
    final project = currentProject.value;
    if (project == null) return;

    final segIndex = activeSegmentIndex.value;
    if (segIndex >= project.segments.length) return;

    final seg = project.segments[segIndex];
    final text = seg.asciiText;

    if (text.isEmpty) {
      Get.snackbar('Error', 'Please enter ASCII text first');
      return;
    }

    if (!AsciiHelper.isAllAscii(text)) {
      Get.snackbar('Error', 'Text contains non-ASCII characters');
      return;
    }

    final Map<int, String> existingDecoys = {};
    for (int i = 0; i < seg.draftMappings.length; i++) {
      existingDecoys[i] = seg.draftMappings[i].decoyPhrase;
    }

    final List<MappingPair> newMappings = [];
    for (int i = 0; i < text.length; i++) {
      final char = text[i];
      final decoy = existingDecoys[i] ?? '';
      newMappings.add(MappingPair(asciiChar: char, decoyPhrase: decoy));
    }

    final updatedSegments = List<MappingSegment>.from(project.segments);
    updatedSegments[segIndex] = seg.copyWith(draftMappings: newMappings);
    currentProject.value = project.copyWith(segments: updatedSegments);

    generateFinalMapping();
    generatePreview();

    Get.snackbar(
      'Success',
      'Generated mappings for ${text.length} characters.',
      snackPosition: SnackPosition.BOTTOM,
    );

    // Auto-navigate to Draft Mapping step
    goToStep(1);
  }

  // ========== Batch Operations ==========

  Future<void> generateAllDraftMappings() async {
    final project = currentProject.value;
    if (project == null) return;

    if (!project.segments.any((s) => s.asciiText.isNotEmpty)) {
      Get.snackbar('Error', 'Please enter ASCII text in at least one segment');
      return;
    }

    // Check for non-ASCII
    for (var seg in project.segments) {
      if (seg.asciiText.isNotEmpty && !AsciiHelper.isAllAscii(seg.asciiText)) {
        Get.snackbar(
          'Error',
          'Segment ${seg.index} contains non-ASCII characters',
        );
        return;
      }
    }

    try {
      isAutoFilling.value = true;
      autoFillMessage.value = 'Generating all draft mappings...';

      // Use compute to run in isolate
      // We pass JSON to be safe across isolate boundaries although objects might work
      final segmentsJson = project.segments.map((s) => s.toJson()).toList();

      final updatedSegmentsJson = await compute(
        _generateAllDraftMappingsIsolate,
        segmentsJson,
      );

      final updatedSegments = updatedSegmentsJson
          .map((j) => MappingSegment.fromJson(j))
          .toList();

      currentProject.value = project.copyWith(segments: updatedSegments);
      generatePreview();

      Get.snackbar('Success', 'Generated draft mappings for all segments');
      goToStep(1);
    } catch (e) {
      Get.snackbar('Error', 'Failed: $e');
    } finally {
      isAutoFilling.value = false;
      autoFillMessage.value = '';
    }
  }

  static List<Map<String, dynamic>> _generateAllDraftMappingsIsolate(
    List<dynamic> segmentsJson,
  ) {
    final segments = segmentsJson
        .map((e) => MappingSegment.fromJson(e as Map<String, dynamic>))
        .toList();
    final updatedSegments = List<MappingSegment>.from(segments);

    for (int i = 0; i < updatedSegments.length; i++) {
      final seg = updatedSegments[i];
      if (seg.asciiText.isEmpty) continue;

      // 1. Generate Draft Mappings
      // Preserve existing decoys by index
      final Map<int, String> existingDraftDecoys = {};
      for (int k = 0; k < seg.draftMappings.length; k++) {
        existingDraftDecoys[k] = seg.draftMappings[k].decoyPhrase;
      }

      final List<MappingPair> newDraftMappings = [];
      for (int k = 0; k < seg.asciiText.length; k++) {
        final char = seg.asciiText[k];
        final decoy = existingDraftDecoys[k] ?? '';
        newDraftMappings.add(MappingPair(asciiChar: char, decoyPhrase: decoy));
      }

      // 2. Generate Final Mappings (re-using static logic)
      final List<MappingPair> finalMappings = _generateFinalMappingIsolate({
        'maxFrequency': seg.maxFrequency,
        'existingDecoys': seg.finalMappings
            .where((m) => m.decoyPhrase.isNotEmpty)
            .map((m) => {'char': m.asciiChar, 'decoy': m.decoyPhrase})
            .toList(),
      });

      // 3. Sync Draft To Final
      final List<MappingPair> updatedFinalMappings = List.from(finalMappings);
      final Map<String, List<String>> charToDecoys = {};

      // Collect all draft decoys grouped by char
      for (var m in newDraftMappings) {
        charToDecoys.putIfAbsent(m.asciiChar, () => []).add(m.decoyPhrase);
      }

      final Set<String> charsInDraft = charToDecoys.keys.toSet();
      final Map<String, int> usedCount = {};

      for (int k = 0; k < updatedFinalMappings.length; k++) {
        final char = updatedFinalMappings[k].asciiChar;

        if (charsInDraft.contains(char)) {
          final decoysForChar = charToDecoys[char]!;
          final currentIdx = usedCount[char] ?? 0;

          if (currentIdx < decoysForChar.length) {
            updatedFinalMappings[k] = MappingPair(
              asciiChar: char,
              decoyPhrase: decoysForChar[currentIdx],
            );
            usedCount[char] = currentIdx + 1;
          } else {
            updatedFinalMappings[k] = MappingPair(
              asciiChar: char,
              decoyPhrase: '',
            );
          }
        }
      }

      updatedSegments[i] = seg.copyWith(
        draftMappings: newDraftMappings,
        finalMappings: updatedFinalMappings,
      );
    }

    return updatedSegments.map((s) => s.toJson()).toList();
  }

  // ========== Final Mapping (Segment-Scoped) ==========

  Future<void> generateFinalMapping() async {
    final project = currentProject.value;
    if (project == null) return;

    final segIndex = activeSegmentIndex.value;
    if (segIndex >= project.segments.length) return;
    final seg = project.segments[segIndex];

    final List<MappingPair> finalMappings = await compute(
      _generateFinalMappingIsolate,
      {
        'maxFrequency': seg.maxFrequency,
        'existingDecoys': seg.finalMappings
            .where((m) => m.decoyPhrase.isNotEmpty)
            .map((m) => {'char': m.asciiChar, 'decoy': m.decoyPhrase})
            .toList(),
      },
    );

    if (isClosed) return;

    final updatedSegments = List<MappingSegment>.from(
      currentProject.value?.segments ?? [],
    );
    if (segIndex >= updatedSegments.length) return;

    updatedSegments[segIndex] = updatedSegments[segIndex].copyWith(
      finalMappings: finalMappings,
    );
    currentProject.value = currentProject.value!.copyWith(
      segments: updatedSegments,
    );

    if (seg.draftMappings.isNotEmpty) {
      _syncDraftToFinal();
    }

    if (!isLoading.value) {
      saveProject();
    }
  }

  static List<MappingPair> _generateFinalMappingIsolate(
    Map<String, dynamic> params,
  ) {
    final int maxFrequency = params['maxFrequency'];
    final List<dynamic> existingDecoyList = params['existingDecoys'];

    final Map<String, List<String>> existingDecoyMap = {};
    for (var item in existingDecoyList) {
      final char = item['char'] as String;
      final decoy = item['decoy'] as String;
      existingDecoyMap.putIfAbsent(char, () => []).add(decoy);
    }

    final List<String> allChars = [];
    for (int i = 32; i <= 126; i++) {
      allChars.add(String.fromCharCode(i));
    }

    allChars.sort(AsciiHelper.compareCustomOrder);

    final List<MappingPair> result = [];
    final int repeats = maxFrequency > 0 ? maxFrequency : 1;

    for (var char in allChars) {
      final decoysForChar = existingDecoyMap[char] ?? [];
      for (int i = 0; i < repeats; i++) {
        String decoy = '';
        if (i < decoysForChar.length) {
          decoy = decoysForChar[i];
        }
        result.add(MappingPair(asciiChar: char, decoyPhrase: decoy));
      }
    }

    return result;
  }

  // ========== Bulk Decoys (Segment-Scoped) ==========

  void clearBulkDecoys() {
    final project = currentProject.value;
    if (project == null) return;

    final segIndex = activeSegmentIndex.value;
    if (segIndex >= project.segments.length) return;
    final seg = project.segments[segIndex];

    final updatedSegments = List<MappingSegment>.from(project.segments);

    if (bulkEditTarget.value == 'Draft') {
      final cleared = seg.draftMappings
          .map((m) => MappingPair(asciiChar: m.asciiChar, decoyPhrase: ''))
          .toList();
      updatedSegments[segIndex] = seg.copyWith(draftMappings: cleared);
    } else {
      final cleared = seg.finalMappings
          .map((m) => MappingPair(asciiChar: m.asciiChar, decoyPhrase: ''))
          .toList();
      updatedSegments[segIndex] = seg.copyWith(finalMappings: cleared);
    }

    currentProject.value = project.copyWith(segments: updatedSegments);
    generatePreview();

    Get.snackbar(
      'Success',
      'Cleared all ${bulkEditTarget.value.toLowerCase()} decoys for segment ${segIndex + 1}',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void applyBulkDecoys(String bulkText) {
    final project = currentProject.value;
    if (project == null) return;

    final segIndex = activeSegmentIndex.value;
    if (segIndex >= project.segments.length) return;
    final seg = project.segments[segIndex];

    final List<String> decoys = [];
    final lines = bulkText.split(RegExp(r'[\n,]'));

    for (var line in lines) {
      final trimmedLine = line.trim();
      if (trimmedLine.isEmpty) continue;

      final match = RegExp(r'^(.+?)\s*[=:]\s*(.+)$').firstMatch(trimmedLine);
      if (match != null) {
        final value = match.group(2)!.trim();
        if (value.isNotEmpty) {
          decoys.add(value);
        }
      } else {
        final words = trimmedLine
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty);
        decoys.addAll(words);
      }
    }

    if (decoys.isEmpty) {
      Get.snackbar('Error', 'No decoys provided');
      return;
    }

    final updatedSegments = List<MappingSegment>.from(project.segments);

    if (bulkEditTarget.value == 'Draft') {
      final List<MappingPair> updatedMappings = List.from(seg.draftMappings);
      for (int i = 0; i < updatedMappings.length && i < decoys.length; i++) {
        updatedMappings[i] = MappingPair(
          asciiChar: updatedMappings[i].asciiChar,
          decoyPhrase: decoys[i],
        );
      }
      updatedSegments[segIndex] = seg.copyWith(draftMappings: updatedMappings);
      currentProject.value = project.copyWith(segments: updatedSegments);
      _syncDraftToFinal();
    } else {
      final List<MappingPair> updatedMappings = List.from(seg.finalMappings);
      const finalMappingLimit = 50;
      for (
        int i = 0;
        i < updatedMappings.length &&
            i < decoys.length &&
            i < finalMappingLimit;
        i++
      ) {
        updatedMappings[i] = MappingPair(
          asciiChar: updatedMappings[i].asciiChar,
          decoyPhrase: decoys[i],
        );
      }
      updatedSegments[segIndex] = seg.copyWith(finalMappings: updatedMappings);
      currentProject.value = project.copyWith(segments: updatedSegments);
      _syncFinalToDraft();
    }

    generatePreview();
    saveProject();

    Get.snackbar(
      'Success',
      'Applied ${decoys.length} decoy values to ${bulkEditTarget.value.toLowerCase()} mapping',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  // ========== Update Mapping (Segment-Scoped) ==========

  void updateMapping(int index, String decoyValue, {bool isFinal = false}) {
    final project = currentProject.value;
    if (project == null) return;

    final segIndex = activeSegmentIndex.value;
    if (segIndex >= project.segments.length) return;
    final seg = project.segments[segIndex];

    final updatedSegments = List<MappingSegment>.from(project.segments);

    if (isFinal) {
      if (index < 0 || index >= seg.finalMappings.length) return;
      final updatedMappings = List<MappingPair>.from(seg.finalMappings);
      updatedMappings[index] = MappingPair(
        asciiChar: updatedMappings[index].asciiChar,
        decoyPhrase: decoyValue,
      );
      updatedSegments[segIndex] = seg.copyWith(finalMappings: updatedMappings);
      currentProject.value = project.copyWith(segments: updatedSegments);
      _syncFinalToDraft();
    } else {
      if (index < 0 || index >= seg.draftMappings.length) return;
      final updatedMappings = List<MappingPair>.from(seg.draftMappings);
      updatedMappings[index] = MappingPair(
        asciiChar: updatedMappings[index].asciiChar,
        decoyPhrase: decoyValue,
      );
      updatedSegments[segIndex] = seg.copyWith(draftMappings: updatedMappings);
      currentProject.value = project.copyWith(segments: updatedSegments);
      _syncDraftToFinal();
    }

    generatePreview();
    saveProject();
  }

  // ========== Sync (Segment-Scoped) ==========

  void _syncDraftToFinal() {
    final project = currentProject.value;
    if (project == null) return;

    final segIndex = activeSegmentIndex.value;
    if (segIndex >= project.segments.length) return;
    final seg = project.segments[segIndex];

    final List<MappingPair> updatedFinalMappings = List.from(seg.finalMappings);

    final Map<String, List<String>> charToDecoys = {};
    for (var m in seg.draftMappings) {
      charToDecoys.putIfAbsent(m.asciiChar, () => []).add(m.decoyPhrase);
    }

    final Set<String> charsInDraft = charToDecoys.keys.toSet();
    final Map<String, int> usedCount = {};

    for (int i = 0; i < updatedFinalMappings.length; i++) {
      final char = updatedFinalMappings[i].asciiChar;

      if (charsInDraft.contains(char)) {
        final decoysForChar = charToDecoys[char]!;
        final currentIdx = usedCount[char] ?? 0;

        if (currentIdx < decoysForChar.length) {
          updatedFinalMappings[i] = MappingPair(
            asciiChar: char,
            decoyPhrase: decoysForChar[currentIdx],
          );
          usedCount[char] = currentIdx + 1;
        } else {
          updatedFinalMappings[i] = MappingPair(
            asciiChar: char,
            decoyPhrase: '',
          );
        }
      }
    }

    final updatedSegments = List<MappingSegment>.from(project.segments);
    updatedSegments[segIndex] = seg.copyWith(
      finalMappings: updatedFinalMappings,
    );
    currentProject.value = project.copyWith(segments: updatedSegments);
  }

  void manualSync() {
    _syncDraftToFinal();
    generatePreview();
    Get.snackbar(
      'Sync',
      'Synchronized Draft to Final Mapping',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 1),
    );
  }

  void _syncFinalToDraft() {
    final project = currentProject.value;
    if (project == null) return;

    final segIndex = activeSegmentIndex.value;
    if (segIndex >= project.segments.length) return;
    final seg = project.segments[segIndex];

    final List<MappingPair> updatedDraftMappings = List.from(seg.draftMappings);

    final Map<String, List<String>> charToDecoys = {};
    for (var m in seg.finalMappings) {
      if (m.decoyPhrase.isNotEmpty) {
        charToDecoys.putIfAbsent(m.asciiChar, () => []).add(m.decoyPhrase);
      }
    }

    final Map<String, int> usedCount = {};
    for (int i = 0; i < updatedDraftMappings.length; i++) {
      final char = updatedDraftMappings[i].asciiChar;
      final decoysForChar = charToDecoys[char] ?? [];
      final currentIdx = usedCount[char] ?? 0;

      if (currentIdx < decoysForChar.length) {
        updatedDraftMappings[i] = MappingPair(
          asciiChar: char,
          decoyPhrase: decoysForChar[currentIdx],
        );
        usedCount[char] = currentIdx + 1;
      } else {
        updatedDraftMappings[i] = MappingPair(asciiChar: char, decoyPhrase: '');
      }
    }

    final updatedSegments = List<MappingSegment>.from(project.segments);
    updatedSegments[segIndex] = seg.copyWith(
      draftMappings: updatedDraftMappings,
    );
    currentProject.value = project.copyWith(segments: updatedSegments);
  }

  // ========== Preview (All Segments — Isolate) ==========

  Future<void> generatePreview() async {
    final project = currentProject.value;
    if (project == null || project.segments.isEmpty) {
      decoyPreviewText.value = '';
      return;
    }

    // Offload to isolate for large datasets
    final result = await compute(_generatePreviewIsolate, {
      'segments': project.segments.map((s) => s.toJson()).toList(),
      'isParagraph': isPreviewParagraph.value,
    });

    if (!isClosed) {
      decoyPreviewText.value = result;
    }
  }

  static String _generatePreviewIsolate(Map<String, dynamic> params) {
    final List<dynamic> segJsonList = params['segments'];
    final bool isParagraph = params['isParagraph'] ?? true;
    final segments = segJsonList
        .map((e) => MappingSegment.fromJson(e as Map<String, dynamic>))
        .toList();

    final StringBuffer buffer = StringBuffer();

    // Build per-segment lookup maps for O(1) access
    for (int s = 0; s < segments.length; s++) {
      final seg = segments[s];

      if (s > 0 && buffer.isNotEmpty) {
        buffer.write(isParagraph ? ' ' : '\n\n');
      }

      // Pre-build a char → first decoy lookup from finalMappings
      final Map<String, String> finalDecoyLookup = {};
      for (var m in seg.finalMappings) {
        if (m.decoyPhrase.isNotEmpty &&
            !finalDecoyLookup.containsKey(m.asciiChar)) {
          finalDecoyLookup[m.asciiChar] = m.decoyPhrase;
        }
      }

      for (var mapping in seg.draftMappings) {
        if (mapping.decoyPhrase.isNotEmpty) {
          buffer.write(mapping.decoyPhrase);
        } else {
          final decoy = finalDecoyLookup[mapping.asciiChar];
          buffer.write(decoy ?? '[?]');
        }
        buffer.write(' ');
      }
    }

    return buffer.toString().trim();
  }

  /// Generate preview text for a single segment (Isolate)
  Future<String> generateSegmentPreview(int segIndex) async {
    final project = currentProject.value;
    if (project == null || segIndex >= project.segments.length) return '';

    final seg = project.segments[segIndex];
    return compute(_generateSegmentPreviewIsolate, seg.toJson());
  }

  static String _generateSegmentPreviewIsolate(Map<String, dynamic> segJson) {
    final seg = MappingSegment.fromJson(segJson);
    final StringBuffer buffer = StringBuffer();

    // Pre-build a char → first decoy lookup from finalMappings
    final Map<String, String> finalDecoyLookup = {};
    for (var m in seg.finalMappings) {
      if (m.decoyPhrase.isNotEmpty &&
          !finalDecoyLookup.containsKey(m.asciiChar)) {
        finalDecoyLookup[m.asciiChar] = m.decoyPhrase;
      }
    }

    for (var mapping in seg.draftMappings) {
      if (mapping.decoyPhrase.isNotEmpty) {
        buffer.write(mapping.decoyPhrase);
      } else {
        final decoy = finalDecoyLookup[mapping.asciiChar];
        buffer.write(decoy ?? '[?]');
      }
      buffer.write(' ');
    }

    return buffer.toString().trim();
  }

  // ========== Export (Project-Level) ==========

  Future<void> exportMappingJson() async {
    if (Get.isDialogOpen ?? false) return;
    final project = currentProject.value;
    if (project == null) return;

    // Validate all segments
    for (int s = 0; s < project.segments.length; s++) {
      final seg = project.segments[s];

      // Check for empty slots
      final emptyMappings = seg.finalMappings
          .where((m) => m.decoyPhrase.isEmpty)
          .toList();
      if (emptyMappings.isNotEmpty) {
        final firstEmpty = emptyMappings.first;
        final index = seg.finalMappings.indexOf(firstEmpty) + 1;
        final char = firstEmpty.asciiChar;

        Get.snackbar(
          'Validation Error',
          'Segment ${s + 1}: Field #$index ($char) is not filled',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      // Check for duplicate decoys within segment
      final dupes = seg.findDuplicateDecoys();
      if (dupes.isNotEmpty) {
        final dupStrings = dupes
            .take(2)
            .map((e) => '"${e.key}" (Field #${e.value.join(", #")})')
            .toList();

        Get.snackbar(
          'Duplicate Decoys in Segment ${s + 1}',
          'Decoy phrases must be unique per segment. Found: ${dupStrings.join("; ")}${dupes.length > 2 ? "..." : ""}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
        );
        return;
      }
    }

    final RxBool isChecked = false.obs;

    final proceed = await Get.dialog<bool>(
      Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Container(
          width: 500,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF2B2B2B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF3C3C3C), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Export',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  InkWell(
                    onTap: () => Get.back(result: false),
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(4.0),
                      child: Icon(Icons.close, color: Colors.grey, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Warning Title
              const Text(
                'File format warning',
                style: TextStyle(
                  color: Color(0xFFFFEB3B), // Yellow phone styling
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),

              // Warning Body
              const Text(
                'When saving this file, make sure the filename ends with .json Removing it may cause this file to become unreadable',
                style: TextStyle(
                  color: Color(0xFFB0BEC5), // Light grey
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),

              // Checkbox
              Obx(
                () => InkWell(
                  onTap: () => isChecked.value = !isChecked.value,
                  child: Row(
                    children: [
                      SizedBox(
                        height: 24,
                        width: 24,
                        child: Checkbox(
                          value: isChecked.value,
                          onChanged: (val) => isChecked.value = val ?? false,
                          activeColor: AppColors.accent,
                          checkColor: Colors.black,
                          side: const BorderSide(color: Colors.grey, width: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'I understand the instruction',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Get.back(result: false),
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFF4A4A4A), // Grey
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  Obx(
                    () => TextButton(
                      onPressed: isChecked.value
                          ? () => Get.back(result: true)
                          : null,
                      style: TextButton.styleFrom(
                        backgroundColor: isChecked.value
                            ? const Color(0xFF212121)
                            : const Color(0xFF2A2A2A),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(
                          0xFF2A2A2A,
                        ).withValues(alpha: 0.5),
                        disabledForegroundColor: Colors.white.withValues(
                          alpha: 0.3,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: Color(0xFF505050)),
                        ),
                      ),
                      child: const Text('Confirm'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (proceed != true) return;

    try {
      final String fileName =
          '${project.name.replaceAll(' ', '_')}_mapping.json';
      final String jsonContent = project.toFinalMappingJsonString();

      // Mobile: Use Share Plus
      if (Platform.isAndroid || Platform.isIOS) {
        final directory = await getTemporaryDirectory();
        final file = File('${directory.path}/$fileName');
        await file.writeAsString(jsonContent);

        // Use share_plus to share the file
        final result = await SharePlus.instance.share(
          ShareParams(files: [XFile(file.path)], text: 'Exported Mapping JSON'),
        );

        if (result.status == ShareResultStatus.success) {
          Get.snackbar(
            'Success',
            'Mapping exported successfully',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        }
      } else {
        // Desktop: Use File Picker
        final String? outputFile = await FilePicker.platform.saveFile(
          dialogTitle: 'Save Mapping JSON',
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: ['json'],
          bytes: Uint8List.fromList(utf8.encode(jsonContent)),
        );

        if (outputFile != null) {
          // FilePicker saves the file automatically, just notify user
          // Note: bytes argument above does the saving in recent versions
          // if saveFile returns a path, we might need to write to it if bytes wasn't enough depending on implementation
          // but typically saveFile with bytes handles it, or returns path for us to write.
          // Correction: FilePicker.saveFile DOES NOT save the file content for us in all implementations
          // It mostly returns the path. Let's write to it to be safe.
          final file = File(outputFile);
          await file.writeAsString(jsonContent);

          Get.snackbar(
            'Success',
            'Mapping exported successfully',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        }
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to export: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> exportDecoyText() async {
    final project = currentProject.value;
    if (project == null || decoyPreviewText.value.isEmpty) {
      Get.snackbar('Error', 'No decoy text to export');
      return;
    }

    try {
      final String fileName = '${project.name.replaceAll(' ', '_')}_decoy.txt';

      final String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Decoy Text',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['txt'],
        bytes: Uint8List.fromList(utf8.encode(decoyPreviewText.value)),
      );

      if (outputFile != null) {
        Get.snackbar(
          'Success',
          'Decoy text exported successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to export decoy text: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // ========== Auto-Fill (Segment-Scoped — Isolate) ==========

  Future<void> autoFillSlots({int mode = 0}) async {
    final project = currentProject.value;
    if (project == null) return;

    final segIndex = activeSegmentIndex.value;
    if (segIndex >= project.segments.length) return;
    final seg = project.segments[segIndex];

    try {
      isAutoFilling.value = true;
      autoFillProgress.value = 0.0;
      autoFillMessage.value = 'Processing in background...';

      // Gather word list from service for the isolate
      final List<String> wordList = _wordService.getRandomWords(
        _wordService.wordCount,
      );

      // Offload entire auto-fill computation to a background Isolate
      final result = await compute(_autoFillIsolate, {
        'draftMappings': seg.draftMappings.map((m) => m.toJson()).toList(),
        'finalMappings': seg.finalMappings.map((m) => m.toJson()).toList(),
        'maxToFill': autoFillBatchSize.value,
        'mode': mode,
        'wordList': wordList,
      });

      if (isClosed) return;

      final List<MappingPair> updatedDraftMappings =
          (result['draftMappings'] as List)
              .map((e) => MappingPair.fromJson(e as Map<String, dynamic>))
              .toList();
      final List<MappingPair> updatedFinalMappings =
          (result['finalMappings'] as List)
              .map((e) => MappingPair.fromJson(e as Map<String, dynamic>))
              .toList();
      final int currentFilled = result['filled'] as int;
      final bool exhausted = result['exhausted'] as bool;

      // Write back
      final finalSegments = List<MappingSegment>.from(project.segments);
      finalSegments[segIndex] = finalSegments[segIndex].copyWith(
        draftMappings: updatedDraftMappings,
        finalMappings: updatedFinalMappings,
      );
      currentProject.value = project.copyWith(segments: finalSegments);

      autoFillProgress.value = 1.0;
      autoFillMessage.value = 'Completed $currentFilled entries';

      await generatePreview();
      await saveProject();

      if (exhausted) {
        Get.snackbar(
          'Auto-Fill Stopped',
          'Ran out of unique characters/words for the selected mode. Some fields may remain empty.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }

      await Future.delayed(const Duration(milliseconds: 500));
    } catch (e) {
      Get.snackbar('Error', 'Auto-fill failed: $e');
    } finally {
      isAutoFilling.value = false;
    }
  }

  /// Static isolate function — runs entirely off the main thread.
  static Map<String, dynamic> _autoFillIsolate(Map<String, dynamic> params) {
    final List<dynamic> draftJsonList = params['draftMappings'];
    final List<dynamic> finalJsonList = params['finalMappings'];
    final int maxToFill = params['maxToFill'];
    final int mode = params['mode'];
    final List<String> wordList = List<String>.from(params['wordList']);

    final draftMappings = draftJsonList
        .map((e) => MappingPair.fromJson(e as Map<String, dynamic>))
        .toList();
    final finalMappings = finalJsonList
        .map((e) => MappingPair.fromJson(e as Map<String, dynamic>))
        .toList();

    final random = Random();

    String generateDecoy(int mode) {
      switch (mode) {
        case 1:
          return _randomAlphanumeric(random, 1);
        case 2:
          return _randomAlphanumeric(random, 2);
        case 3:
          return _randomAlphanumeric(random, 3);
        case 4:
          return _randomAlphanumeric(random, 4);
        case 0:
        default:
          if (wordList.isEmpty) return 'word${random.nextInt(1000)}';
          return wordList[random.nextInt(wordList.length)];
      }
    }

    // Collect existing decoys for uniqueness check
    final Set<String> globalDecoys = {};
    for (var m in finalMappings) {
      if (m.decoyPhrase.isNotEmpty) globalDecoys.add(m.decoyPhrase);
    }
    for (var m in draftMappings) {
      if (m.decoyPhrase.isNotEmpty) globalDecoys.add(m.decoyPhrase);
    }

    int currentFilled = 0;
    bool exhausted = false;

    // 1. Fill Draft Mappings
    for (
      int i = 0;
      i < draftMappings.length && currentFilled < maxToFill;
      i++
    ) {
      if (draftMappings[i].decoyPhrase.isEmpty) {
        String newDecoy;
        int retries = 0;
        const maxRetries = 50;
        bool found = false;

        do {
          newDecoy = generateDecoy(mode);
          retries++;
          if (!globalDecoys.contains(newDecoy)) {
            found = true;
            break;
          }
          if (retries > maxRetries) {
            exhausted = true;
            break;
          }
        } while (true);

        if (exhausted) break;
        if (found) {
          draftMappings[i] = MappingPair(
            asciiChar: draftMappings[i].asciiChar,
            decoyPhrase: newDecoy,
          );
          globalDecoys.add(newDecoy);
          currentFilled++;
        }
      }
    }

    // 2. Sync draft → final
    final Map<String, List<String>> charToDecoys = {};
    for (var m in draftMappings) {
      charToDecoys.putIfAbsent(m.asciiChar, () => []).add(m.decoyPhrase);
    }
    final Map<String, int> usedCount = {};
    for (int i = 0; i < finalMappings.length; i++) {
      final char = finalMappings[i].asciiChar;
      if (charToDecoys.containsKey(char)) {
        final decoysForChar = charToDecoys[char]!;
        final idx = usedCount[char] ?? 0;
        if (idx < decoysForChar.length) {
          finalMappings[i] = MappingPair(
            asciiChar: char,
            decoyPhrase: decoysForChar[idx],
          );
          usedCount[char] = idx + 1;
        }
      }
    }

    // 3. Fill remaining Final Mappings
    if (!exhausted) {
      for (
        int i = 0;
        i < finalMappings.length && currentFilled < maxToFill;
        i++
      ) {
        if (finalMappings[i].decoyPhrase.isEmpty) {
          String newDecoy;
          int retries = 0;
          const maxRetries = 50;
          bool found = false;

          do {
            newDecoy = generateDecoy(mode);
            retries++;
            if (!globalDecoys.contains(newDecoy)) {
              found = true;
              break;
            }
            if (retries > maxRetries) {
              exhausted = true;
              break;
            }
          } while (true);

          if (exhausted) break;
          if (found) {
            finalMappings[i] = MappingPair(
              asciiChar: finalMappings[i].asciiChar,
              decoyPhrase: newDecoy,
            );
            globalDecoys.add(newDecoy);
            currentFilled++;
          }
        }
      }
    }

    return {
      'draftMappings': draftMappings.map((m) => m.toJson()).toList(),
      'finalMappings': finalMappings.map((m) => m.toJson()).toList(),
      'filled': currentFilled,
      'exhausted': exhausted,
    };
  }

  static String _randomAlphanumeric(Random random, int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }
}
