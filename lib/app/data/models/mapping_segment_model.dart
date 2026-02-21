import 'mapping_pair_model.dart';

/// Model untuk satu segment mapping (per ASCII TEXT input).
/// Setiap segment punya mapping sendiri yang terisolasi.
class MappingSegment {
  int index; // 1-based segment index
  String asciiText; // ASCII text for this segment

  // Per-segment stats
  int maxFrequency;
  int totalCharacters;
  int totalSymbols;
  int totalWords;

  // Per-segment mappings
  List<MappingPair> draftMappings; // Sequential order (previously "mappings")
  List<MappingPair> finalMappings; // Grouped & expanded by maxFrequency

  MappingSegment({
    required this.index,
    this.asciiText = '',
    this.maxFrequency = 0,
    this.totalCharacters = 0,
    this.totalSymbols = 0,
    this.totalWords = 0,
    List<MappingPair>? draftMappings,
    List<MappingPair>? finalMappings,
  }) : draftMappings = draftMappings ?? [],
       finalMappings = finalMappings ?? [];

  // ========== Computed Getters ==========

  /// Count of final mappings that have a decoy phrase
  int get filledFinalMappingsCount =>
      finalMappings.where((m) => m.decoyPhrase.isNotEmpty).length;

  /// Count of draft mappings that have a decoy phrase
  int get filledDraftMappingsCount =>
      draftMappings.where((m) => m.decoyPhrase.isNotEmpty).length;

  /// Total number of final mapping slots
  int get totalFinalSlots => finalMappings.length;

  /// Percentage of final slots that are filled (0.0 - 1.0)
  double get filledPercentage {
    if (finalMappings.isEmpty) return 0.0;
    return filledFinalMappingsCount / finalMappings.length;
  }

  /// Whether all final mapping slots are filled
  bool get isComplete =>
      finalMappings.isNotEmpty &&
      filledFinalMappingsCount == finalMappings.length;

  // ========== Validation ==========

  /// Returns a list of (decoyPhrase, [fieldIndices]) for duplicate entries
  /// within this segment. Empty list = valid, no duplicates.
  List<MapEntry<String, List<int>>> findDuplicateDecoys() {
    final Map<String, List<int>> occurrences = {};
    for (int i = 0; i < finalMappings.length; i++) {
      final decoy = finalMappings[i].decoyPhrase;
      if (decoy.isNotEmpty) {
        occurrences.putIfAbsent(decoy, () => []).add(i + 1);
      }
    }
    return occurrences.entries.where((e) => e.value.length > 1).toList();
  }

  /// Whether all decoy values in this segment are unique
  bool get hasValidDecoys => findDuplicateDecoys().isEmpty;

  // ========== Serialization ==========

  /// Convert to JSON for internal storage (full data)
  Map<String, dynamic> toJson() {
    return {
      'index': index,
      'ascii_text': asciiText,
      'max_frequency': maxFrequency,
      'total_characters': totalCharacters,
      'total_symbols': totalSymbols,
      'total_words': totalWords,
      'draft_mappings': draftMappings.map((e) => e.toJson()).toList(),
      'final_mapping': finalMappings.map((e) => e.toJson()).toList(),
    };
  }

  /// Convert to JSON for export (final mapping only, no drafts/stats)
  Map<String, dynamic> toFinalMappingJson() {
    return {
      'index': index,
      'ascii_text': asciiText,
      'final_mapping': finalMappings.map((e) => e.toJson()).toList(),
    };
  }

  /// Create from JSON
  factory MappingSegment.fromJson(Map<String, dynamic> json) {
    return MappingSegment(
      index: json['index'] as int? ?? 1,
      asciiText: json['ascii_text'] as String? ?? '',
      maxFrequency: json['max_frequency'] as int? ?? 0,
      totalCharacters: json['total_characters'] as int? ?? 0,
      totalSymbols: json['total_symbols'] as int? ?? 0,
      totalWords: json['total_words'] as int? ?? 0,
      draftMappings:
          (json['draft_mappings'] as List?)
              ?.map((e) => MappingPair.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      finalMappings:
          (json['final_mapping'] as List?)
              ?.map((e) => MappingPair.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  // ========== Utility ==========

  MappingSegment copyWith({
    int? index,
    String? asciiText,
    int? maxFrequency,
    int? totalCharacters,
    int? totalSymbols,
    int? totalWords,
    List<MappingPair>? draftMappings,
    List<MappingPair>? finalMappings,
  }) {
    return MappingSegment(
      index: index ?? this.index,
      asciiText: asciiText ?? this.asciiText,
      maxFrequency: maxFrequency ?? this.maxFrequency,
      totalCharacters: totalCharacters ?? this.totalCharacters,
      totalSymbols: totalSymbols ?? this.totalSymbols,
      totalWords: totalWords ?? this.totalWords,
      draftMappings: draftMappings ?? List.from(this.draftMappings),
      finalMappings: finalMappings ?? List.from(this.finalMappings),
    );
  }

  @override
  String toString() {
    return 'MappingSegment(index: $index, ascii: "$asciiText", '
        'draft: ${draftMappings.length}, final: ${finalMappings.length})';
  }
}
