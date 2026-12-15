import 'package:flutter/material.dart';

import '../../data/quran_data.dart';
import '../../models/surah.dart';
import '../../theme/app_theme.dart';

class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({
    super.key,
    required this.surah,
    this.initialAyahNumber = 1,
  });

  final Surah surah;
  final int initialAyahNumber;

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  late Surah _currentSurah;
  late int _targetAyahNumber;
  late double _arabicFontSize;
  final Set<int> _bookmarkedAyahs = {};
  bool _isPlayingAudio = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _currentSurah = widget.surah;
    _targetAyahNumber = QuranData.sanitizeAyahNumber(
      widget.surah,
      widget.initialAyahNumber,
    );
    _arabicFontSize = 24.0;

    // Auto-scroll to target Ayah if opening a specific reading position
    if (_targetAyahNumber > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            180.0, // Scroll down smoothly to bring selected Ayah into view
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void didUpdateWidget(QuranReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.surah.number != widget.surah.number ||
        oldWidget.initialAyahNumber != widget.initialAyahNumber) {
      _currentSurah = widget.surah;
      _targetAyahNumber = QuranData.sanitizeAyahNumber(
        widget.surah,
        widget.initialAyahNumber,
      );
      _bookmarkedAyahs.clear();
      _isPlayingAudio = false;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  bool get _hasPrevious => _currentSurah.number > 1;
  bool get _hasNext => _currentSurah.number < 114;

  void _goToPreviousSurah() {
    if (!_hasPrevious) return;
    setState(() {
      _currentSurah = QuranData.surahs[_currentSurah.number - 2];
      _targetAyahNumber = 1;
      _bookmarkedAyahs.clear();
      _isPlayingAudio = false;
    });
  }

  void _goToNextSurah() {
    if (!_hasNext) return;
    setState(() {
      _currentSurah = QuranData.surahs[_currentSurah.number];
      _targetAyahNumber = 1;
      _bookmarkedAyahs.clear();
      _isPlayingAudio = false;
    });
  }

  void _toggleBookmark(int ayahNumber) {
    setState(() {
      if (_bookmarkedAyahs.contains(ayahNumber)) {
        _bookmarkedAyahs.remove(ayahNumber);
      } else {
        _bookmarkedAyahs.add(ayahNumber);
      }
    });

    final isAdded = _bookmarkedAyahs.contains(ayahNumber);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isAdded
                ? 'Ayah $ayahNumber of Surah ${_currentSurah.englishName} bookmarked.'
                : 'Bookmark removed for Ayah $ayahNumber.',
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _toggleAudioPlayback() {
    setState(() {
      _isPlayingAudio = !_isPlayingAudio;
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _isPlayingAudio
                ? 'Audio prototype: Simulating recitation for Surah ${_currentSurah.englishName}.'
                : 'Audio playback paused.',
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _changeFontSize(double delta) {
    setState(() {
      _arabicFontSize = (_arabicFontSize + delta).clamp(18.0, 38.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ayahs = QuranData.getSampleAyahsForSurah(
      _currentSurah,
      bookmarkedAyahs: _bookmarkedAyahs,
      targetAyahNumber: _targetAyahNumber,
    );

    return Scaffold(
      backgroundColor: AppTheme.warmCream,
      appBar: AppBar(
        backgroundColor: AppTheme.warmCream,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.forestGreen),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_currentSurah.number}. ${_currentSurah.englishName}',
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${_currentSurah.englishMeaning} • ${_currentSurah.ayahCount} Ayahs',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          // Audio Prototype Quick Action
          IconButton(
            tooltip: _isPlayingAudio ? 'Pause Audio' : 'Play Audio Prototype',
            icon: Icon(
              _isPlayingAudio ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
              color: AppTheme.forestGreen,
              size: 28,
            ),
            onPressed: _toggleAudioPlayback,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Font Controller Toolbar
            _buildFontControllerBar(),

            // Main Reader Content List
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                children: [
                  // Surah Header Banner
                  _buildSurahBanner(),

                  const SizedBox(height: 16),

                  // Bismillah Header (except At-Tawbah #9)
                  if (_currentSurah.number != 9) _buildBismillahCard(),

                  const SizedBox(height: 16),

                  // List of Ayahs
                  ...ayahs.map((ayah) {
                    final bool isTarget = ayah.number == _targetAyahNumber;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _AyahCard(
                        ayah: ayah,
                        surah: _currentSurah,
                        arabicFontSize: _arabicFontSize,
                        isBookmarked: _bookmarkedAyahs.contains(ayah.number),
                        isHighlighted: isTarget,
                        onBookmarkToggle: () => _toggleBookmark(ayah.number),
                        onPlayAudio: _toggleAudioPlayback,
                        isPlayingAudio: _isPlayingAudio,
                      ),
                    );
                  }),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: _buildBottomNavigationFooter(),
        ),
      ),
    );
  }

  Widget _buildFontControllerBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE8E4D9)),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.format_size_rounded,
            size: 18,
            color: AppTheme.forestGreen,
          ),
          const SizedBox(width: 6),
          const Expanded(
            child: Text(
              'Text Size',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
            ),
          ),
          // Decrease Font Size Button
          IconButton(
            tooltip: 'Decrease Font Size',
            icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
            color: _arabicFontSize > 18.0 ? AppTheme.forestGreen : AppTheme.textMuted,
            onPressed: _arabicFontSize > 18.0 ? () => _changeFontSize(-2.0) : null,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.warmCream,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${_arabicFontSize.toInt()} pt',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: AppTheme.forestGreen,
              ),
            ),
          ),
          // Increase Font Size Button
          IconButton(
            tooltip: 'Increase Font Size',
            icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
            color: _arabicFontSize < 38.0 ? AppTheme.forestGreen : AppTheme.textMuted,
            onPressed: _arabicFontSize < 38.0 ? () => _changeFontSize(2.0) : null,
          ),
        ],
      ),
    );
  }

  Widget _buildSurahBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.forestGreen,
            Color(0xFF0F3628),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppTheme.forestGreen.withValues(alpha: 0.15),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            _currentSurah.arabicName,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Surah ${_currentSurah.englishName}',
            style: const TextStyle(
              color: AppTheme.softGold,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_currentSurah.englishMeaning} • ${_currentSurah.revelationType} • ${_currentSurah.ayahCount} Verses',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBismillahCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E4D9)),
      ),
      child: Column(
        children: [
          const Text(
            'بِسْمِ اللهِ الرَّحْمٰنِ الرَّحِيمِ',
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.forestGreen,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'In the name of Allah, the Most Gracious, the Most Merciful',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textMuted.withValues(alpha: 0.9),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8E4D9)),
      ),
      child: Row(
        children: [
          // Previous Surah Button
          Expanded(
            child: TextButton.icon(
              onPressed: _hasPrevious ? _goToPreviousSurah : null,
              icon: const Icon(Icons.arrow_back_ios_rounded, size: 14),
              label: Text(
                _hasPrevious
                    ? 'Surah ${QuranData.surahs[_currentSurah.number - 2].englishName}'
                    : 'Start of Quran',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                foregroundColor: _hasPrevious ? AppTheme.forestGreen : AppTheme.textMuted,
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Next Surah Button
          Expanded(
            child: TextButton.icon(
              onPressed: _hasNext ? _goToNextSurah : null,
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
              label: Text(
                _hasNext
                    ? 'Surah ${QuranData.surahs[_currentSurah.number].englishName}'
                    : 'End of Quran',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              style: TextButton.styleFrom(
                alignment: Alignment.centerRight,
                foregroundColor: _hasNext ? AppTheme.forestGreen : AppTheme.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AyahCard extends StatelessWidget {
  const _AyahCard({
    required this.ayah,
    required this.surah,
    required this.arabicFontSize,
    required this.isBookmarked,
    this.isHighlighted = false,
    required this.onBookmarkToggle,
    required this.onPlayAudio,
    required this.isPlayingAudio,
  });

  final Ayah ayah;
  final Surah surah;
  final double arabicFontSize;
  final bool isBookmarked;
  final bool isHighlighted;
  final VoidCallback onBookmarkToggle;
  final VoidCallback onPlayAudio;
  final bool isPlayingAudio;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isHighlighted ? const Color(0xFFFFFDF2) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isHighlighted
              ? AppTheme.softGold
              : (isBookmarked ? AppTheme.softGold : const Color(0xFFE8E4D9)),
          width: isHighlighted ? 2.0 : (isBookmarked ? 1.5 : 1.0),
        ),
        boxShadow: isHighlighted
            ? [
                BoxShadow(
                  color: AppTheme.softGold.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isHighlighted) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.softGold.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.softGold,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: Color(0xFF99752C),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'SELECTED AYAH ${ayah.number}',
                      style: const TextStyle(
                        color: Color(0xFF99752C),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Header row with Ayah Number badge and action icons
          Row(
            children: [
              // Ayah Number Badge
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isHighlighted ? AppTheme.softGold.withValues(alpha: 0.2) : AppTheme.warmCream,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.softGold.withValues(alpha: 0.8),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  '${ayah.number}',
                  style: const TextStyle(
                    color: AppTheme.forestGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${surah.number}:${ayah.number}',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),

              // Audio Prototype Icon
              IconButton(
                tooltip: 'Listen to Ayah (Prototype)',
                icon: Icon(
                  isPlayingAudio ? Icons.volume_up_rounded : Icons.volume_mute_rounded,
                  color: isPlayingAudio ? AppTheme.forestGreen : AppTheme.textMuted,
                  size: 20,
                ),
                onPressed: onPlayAudio,
              ),

              // Bookmark Toggle Button
              IconButton(
                tooltip: isBookmarked ? 'Remove Bookmark' : 'Bookmark Ayah',
                icon: Icon(
                  isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                  color: isBookmarked ? AppTheme.softGold : AppTheme.textMuted,
                  size: 22,
                ),
                onPressed: onBookmarkToggle,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Arabic Text Display (RTL Alignment)
          Text(
            ayah.arabicText,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: arabicFontSize,
              height: 1.8,
              fontWeight: FontWeight.bold,
              color: AppTheme.forestGreen,
            ),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFECEFE8)),
          const SizedBox(height: 12),

          // English Translation Display
          Text(
            ayah.translation,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
