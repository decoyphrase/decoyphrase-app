/// Model untuk pasangan karakter ASCII dengan Decoy phrase-nya
class MappingPair {
  final String asciiChar;
  final String decoyPhrase;

  MappingPair({required this.asciiChar, required this.decoyPhrase});

  Map<String, dynamic> toJson() {
    return {'asciiChar': asciiChar, 'decoyPhrase': decoyPhrase};
  }

  factory MappingPair.fromJson(Map<String, dynamic> json) {
    return MappingPair(
      asciiChar: json['asciiChar'] as String,
      decoyPhrase: json['decoyPhrase'] as String,
    );
  }

  @override
  String toString() => 'MappingPair(ascii: $asciiChar, decoy: $decoyPhrase)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MappingPair &&
        other.asciiChar == asciiChar &&
        other.decoyPhrase == decoyPhrase;
  }

  @override
  int get hashCode => asciiChar.hashCode ^ decoyPhrase.hashCode;
}
