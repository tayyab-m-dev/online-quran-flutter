class Surah {
  final int number;
  final String englishName;
  final String englishMeaning;
  final String arabicName;
  final int ayahCount;
  final String revelationType; // 'Meccan' or 'Medinan'

  const Surah({
    required this.number,
    required this.englishName,
    required this.englishMeaning,
    required this.arabicName,
    required this.ayahCount,
    required this.revelationType,
  });

  bool get isMeccan => revelationType.toLowerCase() == 'meccan';
  bool get isMedinan => revelationType.toLowerCase() == 'medinan';
}

class Ayah {
  final int number;
  final String arabicText;
  final String translation;
  final bool isBookmarked;

  const Ayah({
    required this.number,
    required this.arabicText,
    required this.translation,
    this.isBookmarked = false,
  });

  Ayah copyWith({
    int? number,
    String? arabicText,
    String? translation,
    bool? isBookmarked,
  }) {
    return Ayah(
      number: number ?? this.number,
      arabicText: arabicText ?? this.arabicText,
      translation: translation ?? this.translation,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }
}
