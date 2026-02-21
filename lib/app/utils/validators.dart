/// Validator utilities untuk form validation
class Validators {
  /// Validate project name
  static String? validateProjectName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Project name cannot be empty';
    }

    if (value.trim().length < 3) {
      return 'Project name must be at least 3 characters';
    }

    if (value.length > 50) {
      return 'Project name must be less than 50 characters';
    }

    return null;
  }

  /// Validate ASCII text input
  static String? validateAsciiText(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Empty is allowed
    }

    // Check for non-ASCII characters
    for (int i = 0; i < value.length; i++) {
      int charCode = value.codeUnitAt(i);
      if (charCode > 127) {
        return 'Text contains non-ASCII characters at position ${i + 1}';
      }
    }

    return null;
  }

  /// Validate decoy phrase (tidak boleh kosong untuk final mapping)
  static String? validateDecoyPhrase(String? value, {bool required = false}) {
    if (required && (value == null || value.trim().isEmpty)) {
      return 'Decoy phrase cannot be empty';
    }

    if (value != null && value.length > 100) {
      return 'Decoy phrase too long (max 100 characters)';
    }

    return null;
  }

  /// Validate uniqueness of decoy phrases
  static String? validateUniqueDecoys(Map<String, List<String>> finalMapping) {
    final Set<String> seen = {};

    for (var entry in finalMapping.entries) {
      for (var decoy in entry.value) {
        if (decoy.isEmpty) continue; // Skip empty slots

        if (seen.contains(decoy)) {
          return 'Duplicate decoy found: "$decoy"';
        }
        seen.add(decoy);
      }
    }

    return null; // All unique
  }

  /// Check if final mapping is complete (no empty slots)
  static bool isFinalMappingComplete(Map<String, List<String>> finalMapping) {
    for (var entry in finalMapping.entries) {
      for (var decoy in entry.value) {
        if (decoy.isEmpty) {
          return false;
        }
      }
    }
    return true;
  }

  /// Get list of empty slots in final mapping
  static List<String> getEmptySlots(Map<String, List<String>> finalMapping) {
    final List<String> emptySlots = [];

    for (var entry in finalMapping.entries) {
      for (int i = 0; i < entry.value.length; i++) {
        if (entry.value[i].isEmpty) {
          emptySlots.add('${entry.key}[${i + 1}]');
        }
      }
    }

    return emptySlots;
  }

  /// Count total empty slots
  static int countEmptySlots(Map<String, List<String>> finalMapping) {
    int count = 0;

    for (var entry in finalMapping.entries) {
      for (var decoy in entry.value) {
        if (decoy.isEmpty) count++;
      }
    }

    return count;
  }
}

/// Security utilities for file validation
class SecurityValidator {
  /// Scans file bytes for potential malware or malicious patterns
  /// Returns null if clean, error message if suspicious
  static String? scanFile(List<int> bytes, String fileName) {
    if (bytes.isEmpty) return 'File is empty';

    // 1. File size check (Max 5MB for mapping files)
    const maxFileSize = 5 * 1024 * 1024;
    if (bytes.length > maxFileSize) {
      return 'File size exceeds limit (5MB)';
    }

    // 2. Binary content check (Mappings should be text-based JSON)
    // Check first 1KB for high density of null bytes or control characters
    int nullCount = 0;
    int controlCount = 0;
    int sampleSize = bytes.length > 1024 ? 1024 : bytes.length;
    for (int i = 0; i < sampleSize; i++) {
      int byte = bytes[i];
      if (byte == 0) nullCount++;
      if (byte < 32 && byte != 9 && byte != 10 && byte != 13) controlCount++;
    }

    if (nullCount > (sampleSize * 0.1) || controlCount > (sampleSize * 0.2)) {
      return 'Potential binary/malicious content detected in $fileName';
    }

    // 3. Suspicious keyword check in text
    try {
      final content = String.fromCharCodes(bytes).toLowerCase();
      final suspiciousPatterns = [
        '<script>',
        'javascript:',
        'eval(',
        'base64,',
        'exec(',
        'system(',
        'cmd.exe',
        '/bin/sh',
        'powershell',
      ];

      for (final pattern in suspiciousPatterns) {
        if (content.contains(pattern)) {
          return 'Suspicious pattern "$pattern" detected in $fileName';
        }
      }
    } catch (_) {
      // If NOT decodable as string, might still be okay if it's very small,
      // but usually JSON is UTF-8.
    }

    return null; // Clean
  }
}
