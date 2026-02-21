/// Helper class untuk validasi dan operasi terkait ASCII
class AsciiHelper {
  /// Cek apakah string hanya mengandung karakter ASCII (0-127)
  static bool isAllAscii(String text) {
    if (text.isEmpty) return true;
    return text.codeUnits.every((code) => code <= 127);
  }

  /// Hitung frekuensi setiap karakter dalam text
  static Map<String, int> calculateCharFrequency(String text) {
    final Map<String, int> frequency = {};

    for (int i = 0; i < text.length; i++) {
      String char = text[i];
      frequency[char] = (frequency[char] ?? 0) + 1;
    }

    return frequency;
  }

  /// Dapatkan frekuensi maksimum dari text
  static int getMaxFrequency(String text) {
    if (text.isEmpty) return 0;

    final frequency = calculateCharFrequency(text);
    return frequency.values.reduce((a, b) => a > b ? a : b);
  }

  /// Dapatkan karakter unik dari text (untuk draft mapping)
  static Set<String> getUniqueCharacters(String text) {
    return text.split('').toSet();
  }

  /// Hitung jumlah kata (split by space)
  static int countWords(String text) {
    if (text.trim().isEmpty) return 0;
    return text.trim().split(RegExp(r'\s+')).length;
  }

  /// Hitung jumlah simbol (non-alphanumeric, non-space)
  static int countSymbols(String text) {
    int count = 0;
    final symbolRegex = RegExp(r'[^a-zA-Z0-9\s]');

    for (int i = 0; i < text.length; i++) {
      if (symbolRegex.hasMatch(text[i])) {
        count++;
      }
    }

    return count;
  }

  /// Get sorted frequency list (untuk display)
  /// Returns list of MapEntry sorted by frequency descending
  static List<MapEntry<String, int>> getSortedFrequencyList(String text) {
    final frequency = calculateCharFrequency(text);
    final list = frequency.entries.toList();
    list.sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  /// Get sorted frequency list (Alphabetically by Key)
  static List<MapEntry<String, int>> getSortedFrequencyListAlphabetical(
    String text,
  ) {
    final frequency = calculateCharFrequency(text);
    final list = frequency.entries.toList();
    list.sort((a, b) => a.key.compareTo(b.key));
    return list;
  }

  /// Dapatkan karakter dengan frekuensi tertinggi
  static String? getMostFrequentChar(String text) {
    if (text.isEmpty) return null;

    final sorted = getSortedFrequencyList(text);
    return sorted.isNotEmpty ? sorted.first.key : null;
  }

  /// Validasi apakah karakter adalah ASCII printable (32-126)
  static bool isPrintableAscii(String char) {
    if (char.isEmpty) return false;
    int charCode = char.codeUnitAt(0);
    return charCode >= 32 && charCode <= 126;
  }

  /// Get display name untuk karakter (untuk UI)
  static String getCharDisplayName(String char) {
    if (char == ' ') return 'SPACE';
    if (char == '\n') return 'NEWLINE';
    if (char == '\t') return 'TAB';
    return char;
  }

  /// Comparator untuk sorting custom:
  /// 1. Uppercase (A-Z)
  /// 2. Lowercase (a-z)
  /// 3. Digits (0-9)
  /// 4. Others (Special/Controls)
  static int compareCustomOrder(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return 1; // Empty last
    if (b.isEmpty) return -1;

    final charA = a.codeUnitAt(0);
    final charB = b.codeUnitAt(0);

    final typeA = _getCharType(charA);
    final typeB = _getCharType(charB);

    if (typeA != typeB) {
      return typeA.compareTo(typeB);
    }

    // Same type, standard ascii sort
    return a.compareTo(b);
  }

  /// 0 = Uppercase, 1 = Lowercase, 2 = Digit, 3 = Other
  static int _getCharType(int code) {
    if (code >= 65 && code <= 90) return 0; // A-Z
    if (code >= 97 && code <= 122) return 1; // a-z
    if (code >= 48 && code <= 57) return 2; // 0-9
    return 3; // Other
  }
}
