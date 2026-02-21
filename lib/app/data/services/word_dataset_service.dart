import 'dart:math';
import 'package:decoyphrase_app/configuration/app_environment.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:encrypt/encrypt.dart' as encrypt;

/// Service untuk load dan generate random words dari dataset
class WordDatasetService {
  static final WordDatasetService _instance = WordDatasetService._internal();
  factory WordDatasetService() => _instance;
  WordDatasetService._internal();

  List<String> _words = [];
  bool _initialized = false;
  final Random _random = Random();

  // Konfigurasi Kunci Enkripsi (HARUS SAMA DENGAN SCRIPT PYTHON)
  static final String _kKeyString = AppEnvironment.keyString;
  static final String _kIVString = AppEnvironment.ivString;

  /// Initialize - load words from encrypted assets
  Future<void> init() async {
    if (_initialized) return;

    try {
      // 1. Load encrypted string from assets
      final String encryptedBase64 = await rootBundle.loadString(
        'assets/words/english_words.txt',
      );

      if (encryptedBase64.trim().isEmpty) {
        throw Exception("Asset file is empty");
      }

      // 2. Setup Key & IV
      final key = encrypt.Key.fromUtf8(_kKeyString);
      final iv = encrypt.IV.fromUtf8(_kIVString);
      final encrypter = encrypt.Encrypter(
        encrypt.AES(key, mode: encrypt.AESMode.cbc),
      );

      // 3. Decrypt
      final decryptedData = encrypter.decrypt64(
        encryptedBase64.replaceAll('\n', ''),
        iv: iv,
      );

      // 4. Split menjadi List kata
      _words = decryptedData
          .split('\n')
          .where((word) => word.trim().isNotEmpty)
          .toList();

      _initialized = true;
      debugPrint(
        'WordDatasetService: Successfully decrypted and loaded ${_words.length} words',
      );
    } catch (e) {
      debugPrint('WordDatasetService: Failed to load words from assets: $e');
      // Fallback to default word list if decryption fails or file missing
      _initializeFallbackWords();
      _initialized = true;
    }
  }

  /// Fallback word list jika assets tidak tersedia atau gagal decrypt
  void _initializeFallbackWords() {
    _words = [
      'about',
      'accelerando',
      'accent',
      'access',
      'accidental',
      'accordion',
      'acre',
      'action',
      'active',
      'ad',
      'adagietto',
      'adagio',
      'adapter',
      'admin',
      'adventure',
      'age',
      'agitato',
      'air',
      'airport',
      'alarm',
      'alien',
      'alla',
      'allargando',
      'allegretto',
      'allegro',
      'alpha',
      'amber',
      'amp',
      'amplifier',
      'amplitude',
      'ancestor',
      'andante',
      'andantino',
      'angel',
      'angle',
      'animato',
      'ant',
      'anvil',
      'appassionato',
      'apple',
      'arc',
      'area',
      'armor',
      'aroma',
      'array',
      'arrow',
      'assai',
      'attack',
      'audio',
      'augmented',
      'auxiliary',
      'average',
      'award',
      'axe',
      'backup',
      'bad',
      'badge',
      'bagel',
      'bake',
      'balance',
      'ball',
      'balm',
      'banana',
      'band',
      'bandpass',
      'banjo',
      'bank',
      'banner',
      'bar',
      'basil',
      'bass',
      'bassoon',
      'bat',
      'battle',
      'beach',
      'bean',
      'beat',
      'bee',
      'beef',
      'beetle',
      'belt',
      'bend',
      'berry',
      'bet',
      'beta',
      'bike',
      'bill',
      'birth',
      'biscuit',
      'bishop',
      'black',
      'block',
      'bluetooth',
      'bluff',
      'board',
      'boat',
      'body',
      'boil',
      'bolt',
      'bomb',
      'bongos',
      'bonus',
      'book',
      'boolean',
      'boost',
      'border',
      'boss',
      'bow',
      'bowl',
      'box',
      'brake',
      'branch',
      'brand',
      'bravo',
      'bread',
      'breeze',
      'bridge',
      'bright',
      'brillante',
      'bronze',
      'brush',
      'budget',
      'buffer',
      'bulb',
      'bus',
      'butter',
      'butterfly',
      'button',
      'buy',
      'cabasa',
      'cable',
      'cache',
      'cadence',
      'cake',
      'calando',
      'call',
      'camera',
      'cannon',
      'canoe',
      'cantabile',
      'capo',
      'capture',
      'car',
      'card',
      'cards',
      'career',
      'carry',
      'carton',
      'cash',
      'casino',
      'castanets',
      'castle',
      'catch',
      'caterpillar',
      'cave',
      'ceiling',
      'cell',
      'cello',
      'chain',
      'chair',
      'chance',
      'chaos',
      'chapter',
      'char',
      'charlie',
      'charm',
      'chart',
      'chat',
      'check',
      'cheese',
      'chef',
      'cherry',
      'chief',
      'child',
      'china',
      'chip',
      'chisel',
      'chord',
      'chorus',
      'chromatic',
      'chrysalis',
      'cipher',
      'circle',
      'clam',
      'clamp',
      'clarinet',
      'clash',
      'class',
      'claves',
      'clay',
      'clef',
      'click',
      'clip',
      'clock',
      'close',
      'cloth',
      'cloud',
      'clove',
      'club',
      'clutch',
    ];
    debugPrint('WordDatasetService: Loaded ${_words.length} fallback words');
  }

  /// Get random word
  String getRandomWord() {
    if (_words.isEmpty) {
      // Emergency fallback if list is empty
      return 'word${_random.nextInt(1000)}';
    }
    return _words[_random.nextInt(_words.length)];
  }

  /// Get random string dengan panjang tertentu
  String getRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(_random.nextInt(chars.length)),
      ),
    );
  }

  /// Get random alphanumeric (1-4 chars)
  String getRandomAlphanumeric({int? length}) {
    final len = length ?? (_random.nextInt(4) + 1); // 1-4 chars
    return getRandomString(len);
  }

  /// Get multiple random words
  List<String> getRandomWords(int count) {
    return List.generate(count, (_) => getRandomWord());
  }

  /// Check if initialized
  bool get isInitialized => _initialized;

  /// Get total words count
  int get wordCount => _words.length;
}
