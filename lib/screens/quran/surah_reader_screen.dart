import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/quran_models.dart';
import '../auth/guest_login_prompt.dart';
import '../../services/api/api_student_service.dart';
import '../../services/quran_repository.dart';
import '../../services/recitation_service.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';

enum _TranslationChoice { english, urdu, off }

/// Reads one surah, saves the current reading position, and supports audio.
class SurahReaderScreen extends StatefulWidget {
  final Surah surah;
  final int initialVerse;

  const SurahReaderScreen({
    super.key,
    required this.surah,
    this.initialVerse = 1,
  });

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen>
    with WidgetsBindingObserver {
  final ItemScrollController _scrollController = ItemScrollController();
  final ItemPositionsListener _positionsListener =
      ItemPositionsListener.create();
  final UserStateService _state = UserStateService.instance;

  late Surah _surah;
  Timer? _saveTimer;
  late int _currentVerse;
  int? _lastAudioVerse;
  final Stopwatch _readingStopwatch = Stopwatch();
  final Set<int> _translationAyahs = <int>{};
  Timer? _activityTimer;
  Future<void> _activitySaveQueue = Future<void>.value();
  late String _readingSessionId;
  late String _sessionLocalDate;
  late int _sessionStartAyah;
  int _sessionAyahsRead = 0;

  @override
  void initState() {
    super.initState();
    _surah = widget.surah;
    _currentVerse = widget.initialVerse.clamp(1, _surah.verses.length);
    _readingSessionId = ApiStudentService.createSessionId();
    _sessionLocalDate = _localDate(DateTime.now());
    _sessionStartAyah = _currentVerse;
    _readingStopwatch.start();
    _activityTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _saveLastRead(),
    );
    WidgetsBinding.instance.addObserver(this);
    _positionsListener.itemPositions.addListener(_onPositionsChanged);
    RecitationService.instance.addListener(_onAudioChanged);
  }

  @override
  void didUpdateWidget(covariant SurahReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.surah.number != widget.surah.number) {
      _enqueueActivitySnapshot();
      _surah = widget.surah;
      _currentVerse = widget.initialVerse.clamp(1, _surah.verses.length);
      _resetReadingSession(_currentVerse);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _readingStopwatch.stop();
      _saveLastRead();
    } else if (state == AppLifecycleState.resumed &&
        !_readingStopwatch.isRunning) {
      _readingStopwatch.start();
    }
  }

  /// Keeps the verse being recited selected and in view.
  void _onAudioChanged() {
    final recitation = RecitationService.instance;
    if (!mounted || recitation.surah != _surah.number) return;
    final verse = recitation.verse;
    if (verse == null) return;

    if (_currentVerse != verse) {
      setState(() => _currentVerse = verse);
      _scheduleSaveLastRead();
    }
    if (verse != _lastAudioVerse && _scrollController.isAttached) {
      _lastAudioVerse = verse;
      _scrollController.scrollTo(
        index: verse,
        duration: const Duration(milliseconds: 350),
        alignment: 0.05,
      );
    }
  }

  void _onPositionsChanged() {
    final positions = _positionsListener.itemPositions.value;
    _rotateSessionForLocalDay();
    _recordVisibleTranslationAyahs();
    int? firstVisibleIndex;
    for (final position in positions) {
      if (position.itemTrailingEdge <= 0) continue;
      if (firstVisibleIndex == null || position.index < firstVisibleIndex) {
        firstVisibleIndex = position.index;
      }
    }
    if (firstVisibleIndex == null) return;

    final verseIndex = firstVisibleIndex.clamp(1, _surah.verses.length);
    final verse = _surah.verses[verseIndex - 1].number;
    if (_currentVerse != verse && mounted) {
      setState(() => _currentVerse = verse);
    }
    _scheduleSaveLastRead();
  }

  void _scheduleSaveLastRead() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), _saveLastRead);
  }

  void _saveLastRead() {
    _rotateSessionForLocalDay();
    _sessionAyahsRead += _state.setLastRead(_surah.number, _currentVerse);
    _recordVisibleTranslationAyahs();
    _enqueueActivitySnapshot();
  }

  void _rotateSessionForLocalDay() {
    final today = _localDate(DateTime.now());
    if (_sessionLocalDate == today) return;

    _enqueueActivitySnapshot();
    _resetReadingSession(_currentVerse);
  }

  void _resetReadingSession(int ayah) {
    final wasRunning = _readingStopwatch.isRunning;
    _readingStopwatch
      ..stop()
      ..reset();
    if (wasRunning) _readingStopwatch.start();

    _readingSessionId = ApiStudentService.createSessionId();
    _sessionLocalDate = _localDate(DateTime.now());
    _sessionStartAyah = ayah;
    _sessionAyahsRead = 0;
    _translationAyahs.clear();
  }

  void _recordVisibleTranslationAyahs() {
    if (_translationChoice == _TranslationChoice.off) return;

    for (final position in _positionsListener.itemPositions.value) {
      if (position.index <= 0 ||
          position.itemTrailingEdge <= 0 ||
          position.itemLeadingEdge >= 1) {
        continue;
      }
      final verseIndex = position.index - 1;
      if (verseIndex < _surah.verses.length) {
        _translationAyahs.add(_surah.verses[verseIndex].number);
      }
    }
  }

  String _localDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  void _enqueueActivitySnapshot() {
    final durationSeconds = _readingStopwatch.elapsed.inSeconds;
    final ayahsRead = _sessionAyahsRead;
    final translationAyahs = _translationAyahs.length;
    if (durationSeconds == 0 && ayahsRead == 0 && translationAyahs == 0) {
      return;
    }

    final sessionId = _readingSessionId;
    final surahNumber = _surah.number;
    final startAyah = _sessionStartAyah;
    final endAyah = _currentVerse;
    _activitySaveQueue = _activitySaveQueue.then((_) async {
      try {
        await ApiStudentService.instance.recordReadingSession(
          sessionId: sessionId,
          surahNumber: surahNumber,
          startAyah: startAyah,
          endAyah: endAyah,
          ayahsRead: ayahsRead,
          translationAyahs: translationAyahs,
          durationSeconds: durationSeconds,
        );
      } catch (error) {
        debugPrint('Could not sync signed-in reading activity: $error');
        if (mounted) {
          _showMessage('Reading activity could not sync. It will retry.');
        }
      }
    });
  }

  void _selectVerse(int verse) {
    if (_currentVerse != verse) {
      setState(() => _currentVerse = verse);
    }
    _scheduleSaveLastRead();
    if (_scrollController.isAttached) {
      _scrollController.scrollTo(
        index: verse,
        duration: const Duration(milliseconds: 250),
        alignment: 0.12,
      );
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _activityTimer?.cancel();
    _readingStopwatch.stop();
    WidgetsBinding.instance.removeObserver(this);
    _saveLastRead();
    RecitationService.instance.removeListener(_onAudioChanged);
    scheduleMicrotask(() => RecitationService.instance.stop());
    _positionsListener.itemPositions.removeListener(_onPositionsChanged);
    super.dispose();
  }

  Future<void> _pickSurah() async {
    final List<Surah> surahs;
    try {
      surahs = await QuranRepository.instance.load();
    } catch (error) {
      _showMessage('Could not load the Quran data: $error');
      return;
    }
    if (!mounted) return;
    final picked = await showModalBottomSheet<Surah>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivoryLight,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, controller) => ListView.builder(
          controller: controller,
          itemCount: surahs.length,
          itemBuilder: (context, index) {
            final surah = surahs[index];
            return ListTile(
              selected: surah.number == _surah.number,
              leading: StarBadge(label: '${surah.number}', size: 38),
              title: Text(
                surah.transliteration,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(surah.englishMeaning),
              trailing: Text(
                surah.arabicName,
                textDirection: TextDirection.rtl,
                style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 22),
              ),
              onTap: () => Navigator.pop(context, surah),
            );
          },
        ),
      ),
    );
    if (picked != null && picked.number != _surah.number) {
      await _changeSurah(picked);
    }
  }

  Future<void> _changeSurahBy(int offset) async {
    final targetNumber = _surah.number + offset;
    if (targetNumber < 1 || targetNumber > 114) return;
    try {
      final surahs = await QuranRepository.instance.load();
      await _changeSurah(surahs[targetNumber - 1]);
    } catch (error) {
      _showMessage('Could not load the selected Surah: $error');
    }
  }

  Future<void> _changeSurah(Surah surah) async {
    _saveTimer?.cancel();
    _saveLastRead();
    await RecitationService.instance.stop();
    if (!mounted) return;
    setState(() {
      _surah = surah;
      _currentVerse = 1;
      _lastAudioVerse = null;
    });
    _resetReadingSession(_currentVerse);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.isAttached) {
        _scrollController.jumpTo(index: 0);
      }
    });
    await RecitationService.instance.playSurah(
      surah.number,
      surah.verses.length,
    );
  }

  _TranslationChoice get _translationChoice {
    if (_state.showUrdu && !_state.showEnglish) {
      return _TranslationChoice.urdu;
    }
    if (!_state.showEnglish && !_state.showUrdu) {
      return _TranslationChoice.off;
    }
    return _TranslationChoice.english;
  }

  void _setTranslation(_TranslationChoice choice) {
    _state.setShowEnglish(choice == _TranslationChoice.english);
    _state.setShowUrdu(choice == _TranslationChoice.urdu);
    _rotateSessionForLocalDay();
    _recordVisibleTranslationAyahs();
    _scheduleSaveLastRead();
  }

  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivoryLight,
      builder: (context) => SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([_state, RecitationService.instance]),
          builder: (context, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.8,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Reading settings',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text('Arabic text size: ${_state.arabicFontSize.round()}'),
                    Slider(
                      min: 22,
                      max: 44,
                      divisions: 11,
                      label: _state.arabicFontSize.round().toString(),
                      value: _state.arabicFontSize.clamp(22, 44).toDouble(),
                      onChanged: _state.setArabicFontSize,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Translation',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    _translationOptions(),
                    const SizedBox(height: 8),
                    const Text(
                      'Reciter',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    _reciterDropdown(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _translationOptions() => RadioGroup<_TranslationChoice>(
    groupValue: _translationChoice,
    onChanged: (value) {
      if (value != null) _setTranslation(value);
    },
    child: Column(
      children: [
        for (final choice in _TranslationChoice.values)
          RadioListTile<_TranslationChoice>(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(_translationLabel(choice)),
            value: choice,
          ),
      ],
    ),
  );

  String _translationLabel(_TranslationChoice choice) => switch (choice) {
    _TranslationChoice.english => 'English',
    _TranslationChoice.urdu => 'Urdu',
    _TranslationChoice.off => 'Off',
  };

  Widget _reciterDropdown() => DropdownButton<String>(
    isExpanded: true,
    value: RecitationService.instance.reciter.id,
    items: [
      for (final reciter in RecitationService.reciters)
        DropdownMenuItem(value: reciter.id, child: Text(reciter.name)),
    ],
    onChanged: (id) {
      if (id == null) return;
      RecitationService.instance.setReciter(
        RecitationService.reciters.firstWhere((reciter) => reciter.id == id),
      );
    },
  );

  void _showFontSize() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.ivoryLight,
      builder: (context) => SafeArea(
        child: ListenableBuilder(
          listenable: _state,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Arabic text size: ${_state.arabicFontSize.round()}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Slider(
                  min: 22,
                  max: 44,
                  divisions: 11,
                  label: _state.arabicFontSize.round().toString(),
                  value: _state.arabicFontSize.clamp(22, 44).toDouble(),
                  onChanged: _state.setArabicFontSize,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showTranslationPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.ivoryLight,
      builder: (context) => SafeArea(
        child: ListenableBuilder(
          listenable: _state,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Translation',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                _translationOptions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleBookmark({int? verse}) async {
    if (!await requireSignedIn(context) || !mounted) return;
    final targetVerse = verse ?? _currentVerse;
    final added = _state.toggleBookmark(_surah.number, targetVerse);
    _showMessage(
      added ? 'Bookmarked ${_surah.number}:$targetVerse' : 'Bookmark removed',
    );
  }

  Future<void> _shareVerse(Verse verse) async {
    final translation = _translationChoice == _TranslationChoice.urdu
        ? verse.urdu
        : verse.english;
    final text =
        '${verse.arabic}\n\n$translation\n\n${_surah.number}:${verse.number}';
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (error) {
      _showMessage('Could not open the share sheet: $error');
    }
  }

  Future<void> _copyVerse(Verse verse) async {
    final buffer = StringBuffer()
      ..writeln(verse.arabic)
      ..writeln();
    if (_state.showEnglish) buffer.writeln(verse.english);
    if (_state.showUrdu) buffer.writeln(verse.urdu);
    buffer.write('${_surah.number}:${verse.number}');
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (mounted) _showMessage('Verse copied');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final startIndex = _currentVerse <= 1 ? 0 : _currentVerse;
    return Scaffold(
      backgroundColor: AppColors.ivoryLight,
      appBar: AppBar(
        centerTitle: true,
        title: InkWell(
          onTap: _pickSurah,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              _surah.transliteration,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'CormorantGaramond',
                fontWeight: FontWeight.w700,
                fontSize: 24,
              ),
            ),
          ),
        ),
        actions: [
          ListenableBuilder(
            listenable: _state,
            builder: (context, _) {
              final marked = _state.isBookmarked(_surah.number, _currentVerse);
              return IconButton(
                tooltip: marked ? 'Remove bookmark' : 'Bookmark selected Ayah',
                icon: Icon(marked ? Icons.bookmark : Icons.bookmark_border),
                onPressed: _toggleBookmark,
              );
            },
          ),
          IconButton(
            tooltip: 'Reading settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _showSettings,
          ),
        ],
      ),
      bottomNavigationBar: _ReaderBottomBar(
        surah: _surah,
        currentVerse: () => _currentVerse,
        onPreviousSurah: () => _changeSurahBy(-1),
        onNextSurah: () => _changeSurahBy(1),
        onFontSize: _showFontSize,
        onTranslation: _showTranslationPicker,
        onBookmark: _toggleBookmark,
        onShare: () {
          final verse = _surah.verses[_currentVerse - 1];
          _shareVerse(verse);
        },
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListenableBuilder(
            listenable: Listenable.merge([_state, RecitationService.instance]),
            builder: (context, _) => ScrollablePositionedList.builder(
              itemScrollController: _scrollController,
              itemPositionsListener: _positionsListener,
              initialScrollIndex: startIndex,
              itemCount: _surah.verses.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) return _SurahHeader(surah: _surah);
                final verse = _surah.verses[index - 1];
                final recitation = RecitationService.instance;
                final selected =
                    verse.number == _currentVerse ||
                    recitation.isCurrent(_surah.number, verse.number);
                return _VerseTile(
                  surah: _surah,
                  verse: verse,
                  state: _state,
                  selected: selected,
                  translation: _translationChoice,
                  onTap: () => _selectVerse(verse.number),
                  onPlay: () => RecitationService.instance.toggleVerse(
                    _surah.number,
                    verse.number,
                    _surah.verses.length,
                  ),
                  onBookmark: () {
                    _selectVerse(verse.number);
                    _toggleBookmark(verse: verse.number);
                  },
                  onCopy: () => _copyVerse(verse),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ReaderBottomBar extends StatelessWidget {
  final Surah surah;
  final int Function() currentVerse;
  final VoidCallback onPreviousSurah;
  final VoidCallback onNextSurah;
  final VoidCallback onFontSize;
  final VoidCallback onTranslation;
  final VoidCallback onBookmark;
  final VoidCallback onShare;

  const _ReaderBottomBar({
    required this.surah,
    required this.currentVerse,
    required this.onPreviousSurah,
    required this.onNextSurah,
    required this.onFontSize,
    required this.onTranslation,
    required this.onBookmark,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        color: AppColors.emerald,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: _AudioPanel(
              surah: surah,
              currentVerse: currentVerse,
              onPreviousSurah: onPreviousSurah,
              onNextSurah: onNextSurah,
            ),
          ),
        ),
      ),
      Container(
        color: AppColors.ivoryLight,
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Row(
                children: [
                  _ToolbarItem(
                    icon: Icons.text_fields,
                    label: 'Font size',
                    onTap: onFontSize,
                  ),
                  _ToolbarItem(
                    icon: Icons.translate,
                    label: 'Translation',
                    onTap: onTranslation,
                  ),
                  _ToolbarItem(
                    icon: Icons.bookmark_border,
                    label: 'Bookmark',
                    onTap: onBookmark,
                  ),
                  _ToolbarItem(
                    icon: Icons.share_outlined,
                    label: 'Share',
                    onTap: onShare,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _AudioPanel extends StatelessWidget {
  final Surah surah;
  final int Function() currentVerse;
  final VoidCallback onPreviousSurah;
  final VoidCallback onNextSurah;

  const _AudioPanel({
    required this.surah,
    required this.currentVerse,
    required this.onPreviousSurah,
    required this.onNextSurah,
  });

  String _timeLabel(Duration? duration) {
    if (duration == null || duration.isNegative) return '--:--';
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final totalVerses = surah.verses.length;
    return ListenableBuilder(
      listenable: Listenable.merge([
        RecitationService.instance,
        UserStateService.instance,
      ]),
      builder: (context, _) {
        final recitation = RecitationService.instance;
        final mine = recitation.surah == surah.number;
        final verse = mine && recitation.verse != null
            ? recitation.verse!
            : currentVerse().clamp(1, totalVerses).toInt();
        final isPlaying = mine && recitation.playing;
        final duration = mine ? recitation.duration : null;
        final position = mine ? recitation.position : Duration.zero;
        final progress = duration == null || duration.inMilliseconds == 0
            ? 0.0
            : (position.inMilliseconds / duration.inMilliseconds)
                  .clamp(0.0, 1.0)
                  .toDouble();

        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: isPlaying ? 'Pause recitation' : 'Play recitation',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.emerald,
                    ),
                    icon: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    onPressed: () => recitation.toggleVerse(
                      surah.number,
                      verse,
                      totalVerses,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      children: [
                        LinearProgressIndicator(
                          value: progress,
                          minHeight: 5,
                          color: AppColors.gold,
                          backgroundColor: Colors.white24,
                        ),
                        const SizedBox(height: 3),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _timeLabel(position),
                              style: const TextStyle(
                                color: AppColors.ivoryLight,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              _timeLabel(duration),
                              style: const TextStyle(
                                color: AppColors.ivoryLight,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (recitation.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          recitation.error!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ivoryLight,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.goldSoft,
                        ),
                        onPressed: recitation.retry,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              if (recitation.activitySyncError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          recitation.activitySyncError!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ivoryLight,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.goldSoft,
                        ),
                        onPressed: recitation.retryListeningSync,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: PopupMenuButton<Reciter>(
                      tooltip: 'Choose reciter',
                      onSelected: recitation.setReciter,
                      itemBuilder: (context) => [
                        for (final option in RecitationService.reciters)
                          PopupMenuItem(
                            value: option,
                            child: Text(option.name),
                          ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Reciter',
                              style: TextStyle(
                                color: AppColors.goldSoft,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              recitation.reciter.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.ivoryLight,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Previous Surah',
                    visualDensity: VisualDensity.compact,
                    color: AppColors.goldSoft,
                    onPressed: surah.number > 1 ? onPreviousSurah : null,
                    icon: const Icon(Icons.skip_previous_rounded),
                  ),
                  IconButton(
                    tooltip: 'Next Surah',
                    visualDensity: VisualDensity.compact,
                    color: AppColors.goldSoft,
                    onPressed: surah.number < 114 ? onNextSurah : null,
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                  const Spacer(),
                  PopupMenuButton<double>(
                    tooltip: 'Playback speed',
                    onSelected: recitation.setSpeed,
                    itemBuilder: (context) => [
                      for (final speed in const [0.75, 1.0, 1.25, 1.5])
                        PopupMenuItem(value: speed, child: Text('${speed}x')),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: Text(
                        '${recitation.speed}x',
                        style: const TextStyle(
                          color: AppColors.goldSoft,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ToolbarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ToolbarItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.emerald, size: 21),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SurahHeader extends StatelessWidget {
  final Surah surah;
  const _SurahHeader({required this.surah});

  @override
  Widget build(BuildContext context) {
    final showBismillah = surah.number != 1 && surah.number != 9;
    final bismillah = QuranRepository.instance.bismillah;

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.emerald,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold, width: 1.4),
      ),
      child: Column(
        children: [
          Text(
            surah.arabicName,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: 'AmiriQuran',
              fontSize: 36,
              color: AppColors.goldSoft,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${surah.transliteration} • ${surah.englishMeaning}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            '${surah.revelationLabel} • ${surah.totalVerses} verses',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
          ),
          if (showBismillah && bismillah != null) ...[
            const SizedBox(height: 12),
            Text(
              bismillah,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: 28,
                height: 1.8,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VerseTile extends StatelessWidget {
  final Surah surah;
  final Verse verse;
  final UserStateService state;
  final bool selected;
  final _TranslationChoice translation;
  final VoidCallback onTap;
  final VoidCallback onPlay;
  final VoidCallback onBookmark;
  final VoidCallback onCopy;

  const _VerseTile({
    required this.surah,
    required this.verse,
    required this.state,
    required this.selected,
    required this.translation,
    required this.onTap,
    required this.onPlay,
    required this.onBookmark,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final recitation = RecitationService.instance;
    final isBookmarked = state.isBookmarked(surah.number, verse.number);
    final playingThisVerse = recitation.isCurrent(surah.number, verse.number);
    final translationText = switch (translation) {
      _TranslationChoice.english => Text(
        verse.english,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.left,
        style: const TextStyle(fontSize: 15, height: 1.5, color: AppColors.ink),
      ),
      _TranslationChoice.urdu => Text(
        verse.urdu,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: const TextStyle(
          fontFamily: 'NotoNastaliqUrdu',
          fontSize: 17,
          height: 2.0,
          color: AppColors.ink,
        ),
      ),
      _TranslationChoice.off => null,
    };

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: selected ? AppColors.paleYellow : AppColors.ivoryLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected
              ? AppColors.gold.withValues(alpha: 0.65)
              : Colors.transparent,
          width: 0.8,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: verse.arabic),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Container(
                        width: 30,
                        height: 30,
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.gold, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${verse.number}',
                          style: const TextStyle(
                            color: AppColors.emerald,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: state.arabicFontSize,
                  height: 2.0,
                  color: AppColors.ink,
                ),
              ),
              if (translationText != null) ...[
                const SizedBox(height: 6),
                translationText,
              ],
              const SizedBox(height: 3),
              Row(
                children: [
                  Text(
                    '${surah.number}:${verse.number}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: playingThisVerse && recitation.playing
                        ? 'Pause Ayah'
                        : 'Play Ayah',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      playingThisVerse && recitation.playing
                          ? Icons.pause_circle_outline
                          : Icons.play_circle_outline,
                    ),
                    color: AppColors.emerald,
                    onPressed: onPlay,
                  ),
                  IconButton(
                    tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark Ayah',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    ),
                    color: AppColors.emerald,
                    onPressed: onBookmark,
                  ),
                  IconButton(
                    tooltip: 'Copy Ayah',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.copy_outlined),
                    color: AppColors.emerald,
                    onPressed: onCopy,
                  ),
                ],
              ),
              const Divider(height: 1, thickness: 0.7, color: AppColors.gold),
            ],
          ),
        ),
      ),
    );
  }
}
