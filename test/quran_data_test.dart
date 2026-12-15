import 'package:flutter_test/flutter_test.dart';
import 'package:online_quran_flutter/data/quran_data.dart';

void main() {
  group('QuranData Verification Tests', () {
    test('Verify exactly 114 Surahs with unique numbers 1 to 114', () {
      expect(QuranData.surahs.length, equals(114));

      final numbers = QuranData.surahs.map((s) => s.number).toList();
      expect(numbers, equals(List.generate(114, (i) => i + 1)));
      expect(numbers.toSet().length, equals(114));
    });

    test('Verify total Ayah count across all 114 Surahs equals 6,236', () {
      final totalAyahs = QuranData.surahs.fold<int>(
        0,
        (sum, surah) => sum + surah.ayahCount,
      );
      expect(totalAyahs, equals(6236));
    });

    test('Verify all revelation types are either Meccan or Medinan', () {
      final meccanCount = QuranData.surahs.where((s) => s.isMeccan).length;
      final medinanCount = QuranData.surahs.where((s) => s.isMedinan).length;

      expect(meccanCount + medinanCount, equals(114));
      expect(meccanCount, equals(86));
      expect(medinanCount, equals(28));
    });

    test('Verify specific key Surah metadata against standard Quran reference', () {
      final fatiha = QuranData.surahs[0];
      expect(fatiha.number, 1);
      expect(fatiha.englishName, 'Al-Fatiha');
      expect(fatiha.arabicName, 'الفاتحة');
      expect(fatiha.ayahCount, 7);
      expect(fatiha.revelationType, 'Meccan');

      final baqarah = QuranData.surahs[1];
      expect(baqarah.number, 2);
      expect(baqarah.englishName, 'Al-Baqarah');
      expect(baqarah.arabicName, 'البقرة');
      expect(baqarah.ayahCount, 286);
      expect(baqarah.revelationType, 'Medinan');

      final yasin = QuranData.surahs[35];
      expect(yasin.number, 36);
      expect(yasin.englishName, 'Ya-Sin');
      expect(yasin.arabicName, 'يس');
      expect(yasin.ayahCount, 83);
      expect(yasin.revelationType, 'Meccan');

      final ikhlas = QuranData.surahs[111];
      expect(ikhlas.number, 112);
      expect(ikhlas.englishName, 'Al-Ikhlas');
      expect(ikhlas.arabicName, 'الإخلاص');
      expect(ikhlas.ayahCount, 4);
      expect(ikhlas.revelationType, 'Meccan');

      final nas = QuranData.surahs[113];
      expect(nas.number, 114);
      expect(nas.englishName, 'An-Nas');
      expect(nas.arabicName, 'الناس');
      expect(nas.ayahCount, 6);
      expect(nas.revelationType, 'Meccan');
    });
  });
}
