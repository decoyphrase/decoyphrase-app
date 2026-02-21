import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../data/models/mapping_project_model.dart';
import '../../data/models/mapping_pair_model.dart';
import '../../data/models/mapping_segment_model.dart';
import '../../data/providers/local_storage_service.dart';
import '../../utils/ascii_helper.dart';
import '../../utils/validators.dart';

class TextGeneratorController extends GetxController
    with WidgetsBindingObserver {
  final LocalStorageService _storage = LocalStorageService();

  // Observables
  final currentProject = Rx<MappingProject?>(null);
  final projects = <MappingProject>[].obs; // List of all variables
  final isLoading = false.obs;
  final isAsciiToDecoy = true.obs; // true = ASCII->Decoy, false = Decoy->ASCII
  final isBulkEntry =
      false.obs; // true = Bulk Entry, false = Single Entry (Segments)
  // Multi-column state (one per segment)
  final inputControllers = <TextEditingController>[].obs;
  final results = <String>[].obs;
  final inputErrors = <String>[].obs;
  final isProcessing = <bool>[].obs; // loading state per column

  // General state
  final isMappingReady = false.obs;
  final uploadedFileName = ''.obs;

  // Bulk state
  final bulkInputController = TextEditingController();
  final bulkResults = <String>[].obs;
  final bulkError = ''.obs;
  final isBulkProcessing = false.obs;
  final filledSegmentsCount = 0.obs;
  bool _isSyncing = false; // Prevent recursive sync loops

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);

    // Auto-clear results and inputs when mode or project changes for consistency
    ever(currentProject, (_) => _rebuildControllers());
    ever(isAsciiToDecoy, (_) => clearSensitiveData());
    ever(isBulkEntry, (_) => clearSensitiveData());

    _initController();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in inputControllers) {
      c.dispose();
    }
    inputControllers.clear();
    bulkInputController.dispose();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      clearSensitiveData();
    }
  }

  void clearSensitiveData() {
    filledSegmentsCount.value = 0;
    for (final c in inputControllers) {
      c.clear();
    }
    for (int i = 0; i < results.length; i++) {
      results[i] = '';
    }
    for (int i = 0; i < inputErrors.length; i++) {
      inputErrors[i] = '';
    }
    bulkInputController.clear();
    bulkResults.clear();
    for (int i = 0; i < (currentProject.value?.segments.length ?? 0); i++) {
      bulkResults.add('');
    }
    bulkError.value = '';
  }

  void _rebuildControllers() {
    // Dispose old
    for (final c in inputControllers) {
      c.dispose();
    }
    inputControllers.clear();
    results.clear();
    inputErrors.clear();
    isProcessing.clear();

    bulkResults.clear();
    final project = currentProject.value;
    if (project != null) {
      for (int i = 0; i < project.segments.length; i++) {
        inputControllers.add(TextEditingController());
        results.add('');
        inputErrors.add('');
        isProcessing.add(false);
        bulkResults.add('');
      }
    }
  }

  Future<void> _initController() async {
    try {
      isLoading.value = true;
      await _storage.init();

      // Load all projects to ensure the list is fresh
      final allProjects = await _storage.loadAllProjects();
      projects.value = allProjects;

      // Load current project
      final projectId = await _storage.getCurrentProjectId();
      if (projectId != null) {
        await loadProject(projectId);
      } else if (allProjects.isNotEmpty) {
        // Fallback to first project if none selected
        await loadProject(allProjects.first.id);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to initialize: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Switching project
  Future<void> switchProject(String? projectId) async {
    if (projectId == null) return;
    await _storage.setCurrentProjectId(projectId);
    await loadProject(projectId);
  }

  /// Load project and check if mapping is ready
  Future<void> loadProject(String projectId) async {
    try {
      final project = await _storage.loadProject(projectId);
      if (project != null) {
        currentProject.value = project;
        _checkMappingReady();
        // Also ensure it is set as current in storage
        await _storage.setCurrentProjectId(projectId);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load project: $e');
    }
  }

  /// Load mapping from uploaded file
  Future<void> loadMappingFromFile(PlatformFile file) async {
    try {
      isLoading.value = true;

      // Malware Validation
      final List<int> fileBytes =
          file.bytes ??
          (file.path != null ? await File(file.path!).readAsBytes() : []);
      final securityError = SecurityValidator.scanFile(fileBytes, file.name);

      if (securityError != null) {
        Get.dialog(
          AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.security, color: Colors.red),
                SizedBox(width: 8),
                Text('Security Warning'),
              ],
            ),
            content: Text(
              'The file "${file.name}" was rejected for security reasons:\n\n$securityError',
              style: const TextStyle(color: Colors.white),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: const Text('I Understand'),
              ),
            ],
          ),
        );
        return;
      }

      String jsonString;
      if (file.bytes != null) {
        // Web or in-memory
        jsonString = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        // Native
        jsonString = await File(file.path!).readAsString();
      } else {
        throw 'File content not accessible';
      }

      final decoded = jsonDecode(jsonString);

      MappingProject project;

      if (decoded is Map<String, dynamic>) {
        // Full project JSON
        project = MappingProject.fromJson(decoded);
      } else if (decoded is List) {
        // Legacy list-only format
        final mappings = decoded
            .map((e) => MappingPair.fromJson(e as Map<String, dynamic>))
            .toList();

        // Reconstruct a minimal project with a single segment
        final id = 'imported_${DateTime.now().millisecondsSinceEpoch}';
        final name = 'Imported Mapping (${file.name})';
        final segment = MappingSegment(index: 1, draftMappings: mappings);
        project = MappingProject(id: id, name: name, segments: [segment]);
      } else {
        throw 'Invalid JSON format. Expected Project or Mapping List.';
      }

      // Check for name collision and handle it
      final allProjects = await _storage.loadAllProjects();
      String finalName = project.name;
      int counter = 1;

      bool nameExists(String name) =>
          allProjects.any((p) => p.name == name && p.id != project.id);

      while (nameExists(finalName)) {
        finalName = "${project.name} ($counter)";
        counter++;
      }

      // Use filename as project name (without extension)
      String fileNameWithoutExtension = file.name;
      if (fileNameWithoutExtension.toLowerCase().endsWith('.json')) {
        fileNameWithoutExtension = fileNameWithoutExtension.substring(
          0,
          fileNameWithoutExtension.length - 5,
        );
      }

      // Always give a new ID for imported projects to ensure they are added to the list
      // and update the name to match the file name.
      project = project.copyWith(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: fileNameWithoutExtension,
      );

      // Save to storage
      await _storage.saveProject(project);

      // Refresh project list to reflect changes in UI (dropdown)
      projects.value = await _storage.loadAllProjects();

      await _storage.setCurrentProjectId(project.id);

      // Load into current project
      currentProject.value = project;
      uploadedFileName.value = file.name;
      _checkMappingReady();

      Get.snackbar(
        'Success',
        'Mapping file loaded: ${project.name}',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to load mapping file: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Get.theme.colorScheme.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Get flattened list of all final mappings from all segments
  List<MappingPair> get allActiveMappings {
    final project = currentProject.value;
    if (project == null) return [];
    return project.segments.expand((s) => s.finalMappings).toList();
  }

  /// Check if final mapping is usable (at least partially complete)
  void _checkMappingReady() {
    final project = currentProject.value;
    if (project == null) {
      isMappingReady.value = false;
      return;
    }

    // Check if there are any filled slots across all segments
    isMappingReady.value = project.totalFilledSlots > 0;
  }

  /// Convert text based on current mode
  /// If [index] is provided, converts only that column.
  /// Otherwise converts all columns.
  Future<void> convert({int? index}) async {
    if (!isMappingReady.value) {
      Get.snackbar(
        'Error',
        'Mapping is not ready. Please create a mapping first.',
      );
      return;
    }

    if (isBulkEntry.value) {
      await _convertBulk();
    } else if (index != null) {
      // Single column conversion
      await _convertColumn(index);
    } else {
      // Convert all columns
      for (int i = 0; i < inputControllers.length; i++) {
        await _convertColumn(i);
      }
    }
  }

  Future<void> _convertBulk() async {
    final input = bulkInputController.text;
    if (input.isEmpty) {
      for (int i = 0; i < bulkResults.length; i++) {
        bulkResults[i] = '';
      }
      bulkError.value = '';
      return;
    }

    try {
      isBulkProcessing.value = true;
      bulkError.value = '';

      final project = currentProject.value!;

      if (isAsciiToDecoy.value) {
        // Validate ASCII
        if (!AsciiHelper.isAllAscii(input)) {
          bulkError.value = 'Text contains non-ASCII characters';
          return;
        }

        // Convert for each segment
        final lines = input.split('\n');
        for (int i = 0; i < project.segments.length; i++) {
          if (i >= lines.length) break;

          final segment = project.segments[i];
          final chunk = lines[i];

          if (chunk.isEmpty) {
            if (i < bulkResults.length) bulkResults[i] = '';
            continue;
          }

          final decoyMap = _buildDecoyMapForSegment(segment);
          final isolateResult = await compute(_asciiToDecoyIsolate, {
            'asciiText': chunk,
            'decoyMap': decoyMap,
          });

          final String? error = isolateResult['error'] as String?;
          if (error != null) {
            bulkError.value = 'Segment ${i + 1}: $error';
            break;
          } else {
            if (i < bulkResults.length) {
              bulkResults[i] = isolateResult['result'] as String;
            }
          }
        }
      } else {
        // Convert for each segment
        // Convert for each segment
        final lines = input.split('\n');
        for (int i = 0; i < project.segments.length; i++) {
          if (i >= lines.length) break;

          final segment = project.segments[i];
          final chunk = lines[i];

          if (chunk.isEmpty) {
            if (i < bulkResults.length) bulkResults[i] = '';
            continue;
          }

          // Build reverse mapping for current segment
          final Map<String, String> reverseMapping = {};
          for (var mapping in segment.finalMappings) {
            if (mapping.decoyPhrase.isNotEmpty) {
              reverseMapping[mapping.decoyPhrase] = mapping.asciiChar;
            }
          }

          final isolateResult = await compute(_decoyToAsciiIsolate, {
            'decoyText': chunk,
            'reverseMapping': reverseMapping,
          });

          final String? error = isolateResult['error'] as String?;
          if (error != null) {
            bulkError.value = 'Segment ${i + 1}: $error';
            break;
          } else {
            if (i < bulkResults.length) {
              bulkResults[i] = isolateResult['result'] as String;
            }
          }
        }
      }
    } catch (e) {
      bulkError.value = 'Error: $e';
    } finally {
      isBulkProcessing.value = false;
    }
  }

  Future<void> _convertColumn(int index) async {
    if (index < 0 || index >= inputControllers.length) return;
    final input = inputControllers[index].text;

    if (input.isEmpty) {
      // Just clear result if input empty
      results[index] = '';
      inputErrors[index] = '';
      return;
    }

    try {
      isProcessing[index] = true;
      if (isAsciiToDecoy.value) {
        await _convertAsciiToDecoy(index, input);
      } else {
        await _convertDecoyToAscii(index, input);
      }
    } catch (e) {
      inputErrors[index] = 'Error: $e';
    } finally {
      isProcessing[index] = false;
    }
  }

  // Helper to build a Char -> List<Decoy> map for ONE segment
  Map<String, List<String>> _buildDecoyMapForSegment(MappingSegment segment) {
    final Map<String, List<String>> map = {};
    for (var mapping in segment.finalMappings) {
      if (mapping.decoyPhrase.isNotEmpty) {
        if (!map.containsKey(mapping.asciiChar)) {
          map[mapping.asciiChar] = [];
        }
        map[mapping.asciiChar]!.add(mapping.decoyPhrase);
      }
    }
    return map;
  }

  /// Convert ASCII text to Decoy phrases for a specific segment
  Future<void> _convertAsciiToDecoy(int index, String asciiText) async {
    // Validate ASCII
    if (!AsciiHelper.isAllAscii(asciiText)) {
      inputErrors[index] = 'Text contains non-ASCII characters';
      return;
    }

    inputErrors[index] = '';
    final project = currentProject.value!;
    if (index >= project.segments.length) return;

    final segment = project.segments[index];

    // Build map on main thread (lightweight)
    final decoyMap = _buildDecoyMapForSegment(segment);

    // Offload the heavy iteration to a background Isolate
    final isolateResult = await compute(_asciiToDecoyIsolate, {
      'asciiText': asciiText,
      'decoyMap': decoyMap,
    });

    final String? error = isolateResult['error'] as String?;
    if (error != null) {
      inputErrors[index] = error;
      return;
    }

    final String converted = isolateResult['result'] as String;
    results[index] = converted;
  }

  /// Convert Decoy phrases back to ASCII text for a specific segment
  Future<void> _convertDecoyToAscii(int index, String decoyText) async {
    inputErrors[index] = '';
    final project = currentProject.value!;
    if (index >= project.segments.length) return;

    final segment = project.segments[index];

    // Build reverse mapping on main thread (lightweight)
    final Map<String, String> reverseMapping = {};
    for (var mapping in segment.finalMappings) {
      if (mapping.decoyPhrase.isNotEmpty) {
        reverseMapping[mapping.decoyPhrase] = mapping.asciiChar;
      }
    }

    // Offload the heavy iteration to a background Isolate
    final isolateResult = await compute(_decoyToAsciiIsolate, {
      'decoyText': decoyText,
      'reverseMapping': reverseMapping,
    });

    final String? error = isolateResult['error'] as String?;
    if (error != null) {
      inputErrors[index] = error;
      return;
    }

    final String converted = isolateResult['result'] as String;
    results[index] = converted;
  }

  /// Clear input and result
  void clear() {
    clearSensitiveData();
  }

  // Clipboard operations - Bulk
  Future<void> cutBulkInput() async {
    if (bulkInputController.text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: bulkInputController.text));
      bulkInputController.clear();
      Get.snackbar('Cut', 'Input text cut');
    }
  }

  Future<void> copyBulkInput() async {
    if (bulkInputController.text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: bulkInputController.text));
      Get.snackbar('Copied', 'Input text copied');
    }
  }

  Future<void> pasteBulkInput() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      bulkInputController.text = data!.text!;
      Get.snackbar('Pasted', 'Text pasted');
    }
  }

  Future<void> cutBulkResult() async {
    final combined = bulkResults.where((r) => r.isNotEmpty).join('\n\n');
    if (combined.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: combined));
      for (int i = 0; i < bulkResults.length; i++) {
        bulkResults[i] = '';
      }
      Get.snackbar('Cut', 'Result cut');
    }
  }

  Future<void> copyBulkResult() async {
    final combined = bulkResults.where((r) => r.isNotEmpty).join('\n\n');
    if (combined.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: combined));
      Get.snackbar('Copied', 'Result copied');
    }
  }

  // Clipboard operations - Specific Column
  Future<void> cutInput(int index) async {
    if (index >= inputControllers.length) return;
    final ctrl = inputControllers[index];
    if (ctrl.text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: ctrl.text));
      ctrl.clear();
      Get.snackbar(
        'Cut',
        'Input text cut to clipboard',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> copyInput(int index) async {
    if (index >= inputControllers.length) return;
    final ctrl = inputControllers[index];
    if (ctrl.text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: ctrl.text));
      Get.snackbar(
        'Copied',
        'Input text copied to clipboard',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> pasteInput(int index) async {
    if (index >= inputControllers.length) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      inputControllers[index].text = data!.text!;
      Get.snackbar(
        'Pasted',
        'Text pasted from clipboard',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> cutResult(int index) async {
    if (index >= results.length) return;
    if (results[index].isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: results[index]));
      results[index] = '';
      Get.snackbar(
        'Cut',
        'Output text cut to clipboard',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> copyResult(int index) async {
    if (index >= results.length) return;
    if (results[index].isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: results[index]));
      Get.snackbar(
        'Copied',
        'Output text copied to clipboard',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> copyBulkSegmentResult(int index) async {
    if (index >= bulkResults.length) return;
    if (bulkResults[index].isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: bulkResults[index]));
      Get.snackbar(
        'Copied',
        'Segment ${index + 1} result copied',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> cutBulkSegmentResult(int index) async {
    if (index >= bulkResults.length) return;
    if (bulkResults[index].isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: bulkResults[index]));
      bulkResults[index] = '';
      Get.snackbar(
        'Cut',
        'Segment ${index + 1} result cut',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> pasteResult(int index) async {
    if (index >= results.length) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      results[index] = data!.text!;
      Get.snackbar(
        'Pasted',
        'Text pasted to output',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  // ========== Sync Logic ==========

  void _updateFilledCount() {
    filledSegmentsCount.value = inputControllers
        .where((c) => c.text.isNotEmpty)
        .length;
  }

  void syncSingleToBulk() {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final buffer = StringBuffer();
      for (int i = 0; i < inputControllers.length; i++) {
        if (i > 0) buffer.write('\n');
        buffer.write(inputControllers[i].text);
      }
      bulkInputController.text = buffer.toString();
      _updateFilledCount();
    } finally {
      _isSyncing = false;
    }
  }

  void syncBulkToSingle(String val) {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final lines = val.split('\n');
      for (int i = 0; i < inputControllers.length; i++) {
        if (i < lines.length) {
          inputControllers[i].text = lines[i];
        } else {
          inputControllers[i].clear();
        }
      }
      _updateFilledCount();
    } finally {
      _isSyncing = false;
    }
  }
}

// ========== Top-Level Isolate Functions ==========

/// Static isolate function for ASCII → Decoy conversion.
Map<String, dynamic> _asciiToDecoyIsolate(Map<String, dynamic> params) {
  final String asciiText = params['asciiText'];
  final Map<String, dynamic> rawDecoyMap = params['decoyMap'];

  // Reconstruct typed map
  final Map<String, List<String>> decoyMap = rawDecoyMap.map(
    (key, value) => MapEntry(key, List<String>.from(value as List)),
  );

  final List<String> decoyTokens = [];
  final Map<String, int> characterUsageCount = {};

  for (int i = 0; i < asciiText.length; i++) {
    String char = asciiText[i];
    final decoyList = decoyMap[char];

    if (decoyList == null || decoyList.isEmpty) {
      return {'error': 'Character "$char" not found in mapping'};
    }

    // DETERMINISTIC SEQUENTIAL PICKING
    final usageIndex = characterUsageCount[char] ?? 0;
    final decoyIndex = usageIndex % decoyList.length;
    final decoy = decoyList[decoyIndex];

    characterUsageCount[char] = usageIndex + 1;
    decoyTokens.add(decoy);
  }

  return {'result': decoyTokens.join(' '), 'tokenCount': decoyTokens.length};
}

/// Static isolate function for Decoy → ASCII conversion.
Map<String, dynamic> _decoyToAsciiIsolate(Map<String, dynamic> params) {
  final String decoyText = params['decoyText'];
  final Map<String, dynamic> rawReverseMapping = params['reverseMapping'];

  // Reconstruct typed map
  final Map<String, String> reverseMapping = rawReverseMapping.map(
    (key, value) => MapEntry(key, value as String),
  );

  final tokens = decoyText.trim().split(RegExp(r'\s+'));
  final List<String> asciiChars = [];
  final List<String> invalidTokens = [];

  for (String token in tokens) {
    final asciiChar = reverseMapping[token];
    if (asciiChar == null) {
      invalidTokens.add("'$token'");
      continue;
    }
    asciiChars.add(asciiChar);
  }

  if (invalidTokens.isNotEmpty) {
    return {'error': 'Decoy tokens not found: ${invalidTokens.join(', ')}'};
  }

  return {
    'result': asciiChars.join(''),
    'tokenCount': tokens.length,
    'charCount': asciiChars.length,
  };
}
