import 'package:flutter_test/flutter_test.dart';
import 'package:decoyphrase_app/app/data/models/mapping_pair_model.dart';
import 'package:decoyphrase_app/app/data/models/mapping_segment_model.dart';
import 'package:decoyphrase_app/app/data/models/mapping_project_model.dart';

void main() {
  // ========== MappingSegment Tests ==========

  group('MappingSegment', () {
    test('toJson and fromJson round-trip', () {
      final segment = MappingSegment(
        index: 1,
        asciiText: 'hello',
        maxFrequency: 5,
        totalCharacters: 5,
        totalSymbols: 0,
        totalWords: 1,
        draftMappings: [
          MappingPair(asciiChar: 'h', decoyPhrase: 'house'),
          MappingPair(asciiChar: 'e', decoyPhrase: 'eagle'),
        ],
        finalMappings: [
          MappingPair(asciiChar: 'h', decoyPhrase: 'house'),
          MappingPair(asciiChar: 'e', decoyPhrase: 'eagle'),
        ],
      );

      final json = segment.toJson();
      final restored = MappingSegment.fromJson(json);

      expect(restored.index, 1);
      expect(restored.asciiText, 'hello');
      expect(restored.maxFrequency, 5);
      expect(restored.totalCharacters, 5);
      expect(restored.draftMappings.length, 2);
      expect(restored.finalMappings.length, 2);
      expect(restored.finalMappings[0].asciiChar, 'h');
      expect(restored.finalMappings[0].decoyPhrase, 'house');
    });

    test(
      'toFinalMappingJson only includes index, ascii_text, final_mapping',
      () {
        final segment = MappingSegment(
          index: 2,
          asciiText: 'world',
          maxFrequency: 3,
          draftMappings: [MappingPair(asciiChar: 'w', decoyPhrase: 'wind')],
          finalMappings: [MappingPair(asciiChar: 'w', decoyPhrase: 'wind')],
        );

        final json = segment.toFinalMappingJson();

        expect(json.containsKey('index'), true);
        expect(json.containsKey('ascii_text'), true);
        expect(json.containsKey('final_mapping'), true);
        expect(json.containsKey('draft_mappings'), false);
        expect(json.containsKey('max_frequency'), false);
      },
    );

    test('filledPercentage and isComplete', () {
      final segment = MappingSegment(
        index: 1,
        finalMappings: [
          MappingPair(asciiChar: 'a', decoyPhrase: 'apple'),
          MappingPair(asciiChar: 'b', decoyPhrase: ''),
        ],
      );

      expect(segment.filledFinalMappingsCount, 1);
      expect(segment.filledPercentage, 0.5);
      expect(segment.isComplete, false);

      final full = MappingSegment(
        index: 1,
        finalMappings: [
          MappingPair(asciiChar: 'a', decoyPhrase: 'apple'),
          MappingPair(asciiChar: 'b', decoyPhrase: 'banana'),
        ],
      );

      expect(full.isComplete, true);
    });

    test('findDuplicateDecoys detects duplicates', () {
      final segment = MappingSegment(
        index: 1,
        finalMappings: [
          MappingPair(asciiChar: 'a', decoyPhrase: 'apple'),
          MappingPair(asciiChar: 'b', decoyPhrase: 'banana'),
          MappingPair(asciiChar: 'c', decoyPhrase: 'apple'), // duplicate!
        ],
      );

      final dupes = segment.findDuplicateDecoys();
      expect(dupes.length, 1);
      expect(dupes.first.key, 'apple');
      expect(dupes.first.value, [1, 3]); // 1-based indices
    });

    test('findDuplicateDecoys returns empty for unique decoys', () {
      final segment = MappingSegment(
        index: 1,
        finalMappings: [
          MappingPair(asciiChar: 'a', decoyPhrase: 'apple'),
          MappingPair(asciiChar: 'b', decoyPhrase: 'banana'),
          MappingPair(asciiChar: 'c', decoyPhrase: 'cherry'),
        ],
      );

      expect(segment.findDuplicateDecoys(), isEmpty);
      expect(segment.hasValidDecoys, true);
    });

    test('copyWith creates a proper copy', () {
      final original = MappingSegment(
        index: 1,
        asciiText: 'test',
        maxFrequency: 3,
      );

      final copy = original.copyWith(asciiText: 'modified', index: 2);
      expect(copy.asciiText, 'modified');
      expect(copy.index, 2);
      expect(copy.maxFrequency, 3); // unchanged
      expect(original.asciiText, 'test'); // original untouched
    });
  });

  // ========== MappingProject v2 Tests ==========

  group('MappingProject v2', () {
    test('toJson and fromJson round-trip with multiple segments', () {
      final project = MappingProject(
        id: 'proj-1',
        name: 'Jupiter',
        segments: [
          MappingSegment(
            index: 1,
            asciiText: 'hello',
            finalMappings: [MappingPair(asciiChar: 'h', decoyPhrase: 'house')],
          ),
          MappingSegment(
            index: 2,
            asciiText: 'world',
            finalMappings: [MappingPair(asciiChar: 'w', decoyPhrase: 'wind')],
          ),
        ],
      );

      final json = project.toJson();
      expect(json['version'], '2.0.0');
      expect(json['total_mappings'], 2);

      final restored = MappingProject.fromJson(json);
      expect(restored.id, 'proj-1');
      expect(restored.name, 'Jupiter');
      expect(restored.version, '2.0.0');
      expect(restored.segments.length, 2);
      expect(restored.segments[0].asciiText, 'hello');
      expect(restored.segments[1].asciiText, 'world');
    });

    test('toFinalMappingJson matches v2.0.0 export spec', () {
      final project = MappingProject(
        id: 'proj-1',
        name: 'Jupiter',
        segments: [
          MappingSegment(
            index: 1,
            asciiText: 'hello',
            finalMappings: [MappingPair(asciiChar: 'h', decoyPhrase: 'house')],
          ),
          MappingSegment(
            index: 2,
            asciiText: 'world',
            finalMappings: [MappingPair(asciiChar: 'w', decoyPhrase: 'wind')],
          ),
        ],
      );

      final json = project.toFinalMappingJson();
      expect(json['project'], 'Jupiter');
      expect(json['version'], '2.0.0');
      expect(json['total_mappings'], 2);
      expect(json['mappings'], isList);
      expect((json['mappings'] as List).length, 2);

      final first = (json['mappings'] as List).first as Map<String, dynamic>;
      expect(first['index'], 1);
      expect(first['ascii_text'], 'hello');
      expect(first['final_mapping'], isList);
    });

    test('aggregate stats across segments', () {
      final project = MappingProject(
        id: 'proj-1',
        name: 'Test',
        segments: [
          MappingSegment(
            index: 1,
            finalMappings: [
              MappingPair(asciiChar: 'a', decoyPhrase: 'apple'),
              MappingPair(asciiChar: 'b', decoyPhrase: ''),
            ],
          ),
          MappingSegment(
            index: 2,
            finalMappings: [
              MappingPair(asciiChar: 'c', decoyPhrase: 'cherry'),
              MappingPair(asciiChar: 'd', decoyPhrase: 'date'),
              MappingPair(asciiChar: 'e', decoyPhrase: 'egg'),
            ],
          ),
        ],
      );

      expect(project.totalMappings, 2);
      expect(project.totalSlots, 5);
      expect(project.totalFilledSlots, 4);
      expect(project.isReady, false); // segment 1 has empty slot
    });

    test('validateAllSegments reports per-segment duplicates', () {
      final project = MappingProject(
        id: 'proj-1',
        name: 'Test',
        segments: [
          MappingSegment(
            index: 1,
            finalMappings: [
              MappingPair(asciiChar: 'a', decoyPhrase: 'apple'),
              MappingPair(asciiChar: 'b', decoyPhrase: 'apple'), // dup in seg 1
            ],
          ),
          MappingSegment(
            index: 2,
            finalMappings: [
              MappingPair(
                asciiChar: 'c',
                decoyPhrase: 'apple',
              ), // same as seg 1, but OK cross-segment
              MappingPair(asciiChar: 'd', decoyPhrase: 'date'),
            ],
          ),
        ],
      );

      final errors = project.validateAllSegments();
      expect(errors.containsKey(1), true); // segment 1 has dupes
      expect(errors.containsKey(2), false); // segment 2 is clean
      expect(project.isValid, false);
    });

    test('jsonString round-trip', () {
      final project = MappingProject(
        id: 'proj-1',
        name: 'Test',
        segments: [MappingSegment(index: 1, asciiText: 'abc')],
      );

      final jsonStr = project.toJsonString();
      final restored = MappingProject.fromJsonString(jsonStr);
      expect(restored.segments.length, 1);
      expect(restored.segments.first.asciiText, 'abc');
    });
  });

  // ========== v1 Backward Compatibility Tests ==========

  group('MappingProject v1 backward compatibility', () {
    test('fromJson detects v1 format and wraps into single segment', () {
      final v1Json = {
        'id': 'old-project',
        'name': 'Legacy Project',
        'asciiSeedPhrase': 'hello world',
        'createdAt': '2025-01-01T00:00:00.000',
        'updatedAt': '2025-01-15T00:00:00.000',
        'maxFrequency': 5,
        'totalCharacters': 10,
        'totalSymbols': 1,
        'totalWords': 2,
        'mappings': [
          {'asciiChar': 'h', 'decoyPhrase': 'house'},
          {'asciiChar': 'e', 'decoyPhrase': 'eagle'},
        ],
        'finalMappings': [
          {'asciiChar': 'h', 'decoyPhrase': 'house'},
          {'asciiChar': 'e', 'decoyPhrase': 'eagle'},
        ],
      };

      final project = MappingProject.fromJson(v1Json);

      // Should be upgraded to v2
      expect(project.version, '2.0.0');
      expect(project.segments.length, 1);

      // Segment should contain the v1 data
      final seg = project.segments.first;
      expect(seg.index, 1);
      expect(seg.asciiText, 'hello world');
      expect(seg.maxFrequency, 5);
      expect(seg.totalCharacters, 10);
      expect(seg.draftMappings.length, 2);
      expect(seg.finalMappings.length, 2);

      // v1 compat getters should still work
      expect(project.asciiSeedPhrase, 'hello world');
      expect(project.mappings.length, 2);
      expect(project.finalMappings.length, 2);
    });

    test('v1 export-only format (id, name, updatedAt, finalMappings)', () {
      // This is the format produced by old toFinalMappingJson()
      final v1ExportJson = {
        'id': 'exp-1',
        'name': 'Export Only',
        'updatedAt': '2025-06-01T00:00:00.000',
        'finalMappings': [
          {'asciiChar': 'x', 'decoyPhrase': 'xray'},
        ],
      };

      final project = MappingProject.fromJson(v1ExportJson);
      expect(project.segments.length, 1);
      expect(project.finalMappings.length, 1);
      expect(project.finalMappings.first.decoyPhrase, 'xray');
    });

    test('copyWith preserves v1-style flat param overrides', () {
      final project = MappingProject(
        id: 'p1',
        name: 'Test',
        segments: [MappingSegment(index: 1, asciiText: 'abc')],
      );

      final updated = project.copyWith(
        asciiSeedPhrase: 'xyz',
        maxFrequency: 10,
      );

      expect(updated.segments.first.asciiText, 'xyz');
      expect(updated.segments.first.maxFrequency, 10);
    });
  });

  // ========== Edge Cases ==========

  group('Edge cases', () {
    test('empty project', () {
      final project = MappingProject(id: 'empty', name: 'Empty');
      expect(project.segments, isEmpty);
      expect(project.totalMappings, 0);
      expect(project.totalSlots, 0);
      expect(project.filledPercentage, 0.0);
      expect(project.isReady, false);
      expect(project.asciiSeedPhrase, '');
      expect(project.mappings, isEmpty);
      expect(project.finalMappings, isEmpty);
    });

    test('empty segment filledPercentage is 0', () {
      final segment = MappingSegment(index: 1);
      expect(segment.filledPercentage, 0.0);
      expect(segment.isComplete, false);
    });

    test('fromJson with missing fields uses defaults', () {
      final minimal = {'id': 'min', 'name': 'Minimal'};
      final project = MappingProject.fromJson(minimal);
      expect(project.segments.length, 1); // v1 wrap with empty segment
      expect(project.version, '2.0.0');
    });
  });
}
