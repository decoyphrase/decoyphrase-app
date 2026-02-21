import 'dart:convert';
import 'mapping_pair_model.dart';
import 'mapping_segment_model.dart';

/// Model utama untuk menyimpan satu project mapping.
/// v2.0.0: Supports multiple segments (multi ASCII TEXT mapping).
/// v1.0.0: Backward compatible — single flat mapping wrapped into one segment.
class MappingProject {
  String id;
  String name;
  String version; // "1.0.0" or "2.0.0"
  DateTime createdAt;
  DateTime updatedAt;

  /// Array of mapping segments (one per ASCII TEXT input)
  List<MappingSegment> segments;

  MappingProject({
    required this.id,
    required this.name,
    this.version = '2.0.0',
    DateTime? createdAt,
    DateTime? updatedAt,
    List<MappingSegment>? segments,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now(),
       segments = segments ?? [];

  // ========== Aggregate Computed Getters ==========

  /// Total number of segments
  int get totalMappings => segments.length;

  /// Sum of all final mapping slots across all segments
  int get totalSlots => segments.fold(0, (sum, s) => sum + s.totalFinalSlots);

  /// Sum of all filled final mapping slots across all segments
  int get totalFilledSlots =>
      segments.fold(0, (sum, s) => sum + s.filledFinalMappingsCount);

  /// Overall fill percentage (0.0 - 1.0)
  double get filledPercentage {
    if (totalSlots == 0) return 0.0;
    return totalFilledSlots / totalSlots;
  }

  /// Whether all segments are 100% filled
  bool get isReady =>
      segments.isNotEmpty && segments.every((s) => s.isComplete);

  /// Status string for UI display
  String get statusLabel => isReady ? 'Ready' : 'Incomplete';

  // ========== Backward Compat Getters (v1 convenience) ==========

  /// Returns the ASCII text of the first segment (v1 compat).
  /// For v2, use segments directly.
  String get asciiSeedPhrase =>
      segments.isNotEmpty ? segments.first.asciiText : '';

  /// Flat access to first segment's draft mappings (v1 compat).
  List<MappingPair> get mappings =>
      segments.isNotEmpty ? segments.first.draftMappings : [];

  /// Flat access to first segment's final mappings (v1 compat).
  List<MappingPair> get finalMappings =>
      segments.isNotEmpty ? segments.first.finalMappings : [];

  /// v1 compat stats getters (first segment)
  int get maxFrequency => segments.isNotEmpty ? segments.first.maxFrequency : 0;
  int get totalCharacters =>
      segments.isNotEmpty ? segments.first.totalCharacters : 0;
  int get totalSymbols => segments.isNotEmpty ? segments.first.totalSymbols : 0;
  int get totalWords => segments.isNotEmpty ? segments.first.totalWords : 0;

  /// Count of filled final mappings (first segment, v1 compat)
  int get filledFinalMappingsCount =>
      segments.isNotEmpty ? segments.first.filledFinalMappingsCount : 0;

  /// Count of filled draft mappings (first segment, v1 compat)
  int get filledDraftMappingsCount =>
      segments.isNotEmpty ? segments.first.filledDraftMappingsCount : 0;

  // ========== Validation ==========

  /// Validates all segments for decoy uniqueness.
  /// Returns map of segmentIndex → list of duplicate entries.
  /// Empty map = all valid.
  Map<int, List<MapEntry<String, List<int>>>> validateAllSegments() {
    final result = <int, List<MapEntry<String, List<int>>>>{};
    for (final segment in segments) {
      final dupes = segment.findDuplicateDecoys();
      if (dupes.isNotEmpty) result[segment.index] = dupes;
    }
    return result;
  }

  /// Whether all segments have unique decoys
  bool get isValid => validateAllSegments().isEmpty;

  // ========== Serialization (v2.0.0 format) ==========

  /// Convert to JSON for internal storage (SharedPreferences)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'version': version,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'total_mappings': segments.length,
      'mappings': segments.map((e) => e.toJson()).toList(),
    };
  }

  /// Convert to JSON for export (final mapping only — v2.0.0 spec)
  Map<String, dynamic> toFinalMappingJson() {
    return {
      'project': name,
      'version': '2.0.0',
      'total_mappings': segments.length,
      'mappings': segments.map((e) => e.toFinalMappingJson()).toList(),
    };
  }

  /// Create from JSON — auto-detects v1 vs v2 format
  factory MappingProject.fromJson(Map<String, dynamic> json) {
    final version = json['version'] as String?;

    // V2 detection: has "version" key AND "mappings" is a list of objects with "index"
    if (version != null && _isV2MappingsFormat(json)) {
      return MappingProject._fromV2Json(json);
    }

    // V1 fallback: wrap everything into a single segment
    return MappingProject._fromV1Json(json);
  }

  /// Check if the "mappings" field is in v2 format (list of objects with "index")
  static bool _isV2MappingsFormat(Map<String, dynamic> json) {
    final mappings = json['mappings'];
    if (mappings is! List || mappings.isEmpty) {
      return true; // empty is ok for v2
    }
    final first = mappings.first;
    return first is Map<String, dynamic> && first.containsKey('index');
  }

  /// Parse v2.0.0 format
  factory MappingProject._fromV2Json(Map<String, dynamic> json) {
    return MappingProject(
      id: json['id'] as String? ?? json['project'] as String? ?? '',
      name: json['name'] as String? ?? json['project'] as String? ?? '',
      version: json['version'] as String? ?? '2.0.0',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
      segments:
          (json['mappings'] as List?)
              ?.map((e) => MappingSegment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  /// Parse v1.0.0 format — wrap flat fields into a single MappingSegment
  factory MappingProject._fromV1Json(Map<String, dynamic> json) {
    // Build a single segment from the flat v1 fields
    final segment = MappingSegment(
      index: 1,
      asciiText:
          json['asciiSeedPhrase'] as String? ??
          json['ascii_text'] as String? ??
          '',
      maxFrequency: json['maxFrequency'] as int? ?? 0,
      totalCharacters: json['totalCharacters'] as int? ?? 0,
      totalSymbols: json['totalSymbols'] as int? ?? 0,
      totalWords: json['totalWords'] as int? ?? 0,
      draftMappings:
          (json['mappings'] as List?)
              ?.map((e) => MappingPair.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      finalMappings:
          (json['finalMappings'] as List?)
              ?.map((e) => MappingPair.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );

    return MappingProject(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      version: '2.0.0', // Upgrade version on load
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
      segments: [segment],
    );
  }

  // ========== String Serialization ==========

  /// Convert to JSON string for SharedPreferences
  String toJsonString() {
    return jsonEncode(toJson());
  }

  /// Convert to JSON string for export (final mapping only)
  String toFinalMappingJsonString() {
    return jsonEncode(toFinalMappingJson());
  }

  /// Create from JSON string
  factory MappingProject.fromJsonString(String jsonString) {
    return MappingProject.fromJson(
      jsonDecode(jsonString) as Map<String, dynamic>,
    );
  }

  // ========== Copy ==========

  MappingProject copyWith({
    String? id,
    String? name,
    String? version,
    String? asciiSeedPhrase,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? maxFrequency,
    int? totalCharacters,
    int? totalSymbols,
    int? totalWords,
    List<MappingPair>? mappings,
    List<MappingPair>? finalMappings,
    List<MappingSegment>? segments,
  }) {
    // If v1-style fields are passed, apply them to the first segment
    List<MappingSegment> newSegments;

    if (segments != null) {
      newSegments = segments;
    } else {
      newSegments = this.segments.map((s) => s.copyWith()).toList();

      // Apply v1-compat field overrides to first segment
      if (newSegments.isNotEmpty) {
        final first = newSegments.first;
        newSegments[0] = first.copyWith(
          asciiText: asciiSeedPhrase ?? first.asciiText,
          maxFrequency: maxFrequency ?? first.maxFrequency,
          totalCharacters: totalCharacters ?? first.totalCharacters,
          totalSymbols: totalSymbols ?? first.totalSymbols,
          totalWords: totalWords ?? first.totalWords,
          draftMappings: mappings ?? first.draftMappings,
          finalMappings: finalMappings ?? first.finalMappings,
        );
      } else if (asciiSeedPhrase != null ||
          mappings != null ||
          finalMappings != null) {
        // No segments exist yet but v1 fields are provided — create one
        newSegments = [
          MappingSegment(
            index: 1,
            asciiText: asciiSeedPhrase ?? '',
            maxFrequency: maxFrequency ?? 0,
            totalCharacters: totalCharacters ?? 0,
            totalSymbols: totalSymbols ?? 0,
            totalWords: totalWords ?? 0,
            draftMappings: mappings,
            finalMappings: finalMappings,
          ),
        ];
      }
    }

    return MappingProject(
      id: id ?? this.id,
      name: name ?? this.name,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      segments: newSegments,
    );
  }

  @override
  String toString() {
    return 'MappingProject(id: $id, name: $name, v: $version, '
        'segments: ${segments.length})';
  }
}

/// Lightweight metadata for project list display.
/// Avoids deserializing full mapping arrays.
class ProjectMetadata {
  final String id;
  final String name;
  final DateTime updatedAt;

  const ProjectMetadata({
    required this.id,
    required this.name,
    required this.updatedAt,
  });

  /// Parse only id, name, updatedAt from a raw JSON map.
  factory ProjectMetadata.fromJson(Map<String, dynamic> json) {
    return ProjectMetadata(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? json['project'] as String? ?? '',
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
    );
  }
}
