import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api/api_student_service.dart';

class Reciter {
  final String id; // folder name on everyayah.com
  final String name;
  const Reciter(this.id, this.name);
}

class _ListeningChunk {
  final String sessionId;
  final int surah;
  final int seconds;

  const _ListeningChunk(this.sessionId, this.surah, this.seconds);
}

/// Verse-by-verse Quran recitation (streams audio from everyayah.com).
/// Needs an internet connection; the text reader still works offline.
class RecitationService extends ChangeNotifier {
  RecitationService._();
  static final RecitationService instance = RecitationService._();

  static const List<Reciter> reciters = [
    Reciter('Alafasy_128kbps', 'Mishary Rashid Alafasy'),
    Reciter('Abdul_Basit_Murattal_192kbps', 'Abdul Basit (Murattal)'),
    Reciter('Husary_128kbps', 'Mahmoud Khalil Al-Husary'),
    Reciter('Minshawy_Murattal_128kbps', 'Mohamed Siddiq Al-Minshawi'),
    Reciter('Abdurrahmaan_As-Sudais_192kbps', 'Abdur-Rahman As-Sudais'),
  ];
  static const _kReciter = 'reciter_v1';

  AudioPlayer? _player; // created on first use so app start can never fail
  int _token = 0; // ignores results of a play request that was replaced
  int _total = 0;
  bool _advancing = false;
  bool _sawReady =
      false; // current verse really started (ignores stale 'completed')
  final Stopwatch _listeningStopwatch = Stopwatch();
  final List<_ListeningChunk> _pendingListening = <_ListeningChunk>[];
  Timer? _listeningTimer;
  int? _listeningSurah;
  bool _flushingListening = false;

  Reciter reciter = reciters.first;
  int? surah;
  int? verse;
  bool playing = false;
  bool loading = false;
  String? error;
  String? activitySyncError;
  Duration position = Duration.zero;
  Duration? duration;
  double speed = 1;

  Future<void> init() async {
    try {
      final p = await SharedPreferences.getInstance();
      final id = p.getString(_kReciter);
      reciter = reciters.firstWhere(
        (r) => r.id == id,
        orElse: () => reciters.first,
      );
    } catch (_) {}
  }

  bool isCurrent(int s, int v) => surah == s && verse == v;
  bool get isActive => verse != null;

  String _url(int s, int v) =>
      'https://everyayah.com/data/${reciter.id}/'
      '${s.toString().padLeft(3, '0')}${v.toString().padLeft(3, '0')}.mp3';

  AudioPlayer _ensure() {
    final existing = _player;
    if (existing != null) return existing;
    final p = AudioPlayer();
    _player = p;
    p.playerStateStream.listen(_onState, onError: _onPlaybackError);
    p.positionStream.listen((value) {
      position = value;
      notifyListeners();
    }, onError: _onPlaybackError);
    p.durationStream.listen((value) {
      duration = value;
      notifyListeners();
    }, onError: _onPlaybackError);
    return p;
  }

  void _onPlaybackError(Object _) {
    error = 'Audio unavailable. Check your internet connection and retry.';
    loading = false;
    playing = false;
    unawaited(_finishListeningSegment());
    notifyListeners();
  }

  void _onState(PlayerState st) {
    final wasPlaying = playing;
    if (st.processingState == ProcessingState.ready) _sawReady = true;
    if (st.processingState == ProcessingState.completed) {
      // A 'completed' that arrives before this verse was ready is left over
      // from the previous verse: ignore it.
      if (_sawReady) _onCompleted();
      return;
    }
    loading =
        st.processingState == ProcessingState.loading ||
        st.processingState == ProcessingState.buffering;
    playing = st.playing;
    if (playing && !wasPlaying && surah != null) {
      _startListeningSegment(surah!);
    } else if (wasPlaying && !playing) {
      unawaited(_finishListeningSegment());
    }
    notifyListeners();
  }

  void _onCompleted() {
    if (_advancing) return;
    _sawReady = false;
    final s = surah, v = verse;
    if (s != null && v != null && v < _total) {
      _advancing = true;
      _play(s, v + 1).whenComplete(() => _advancing = false);
    } else {
      surah = null;
      verse = null;
      playing = false;
      loading = false;
      unawaited(_finishListeningSegment());
      notifyListeners();
    }
  }

  Future<void> _play(int s, int v) async {
    final token = ++_token;
    final previousSurah = surah;
    if (previousSurah != null && previousSurah != s) {
      await _finishListeningSegment();
      if (token != _token) return;
    }
    surah = s;
    verse = v;
    error = null;
    loading = true;
    playing = false;
    position = Duration.zero;
    duration = null;
    notifyListeners();
    try {
      final p = _ensure();
      _sawReady = false;
      // Reset first: after a verse ends the player still says "playing",
      // which would make the next play() do nothing (silent verses).
      await p.stop();
      if (token != _token) return;
      await p.setUrl(_url(s, v));
      if (token != _token) return;
      await p.setSpeed(speed);
      if (token != _token) return;
      unawaited(
        p.play().catchError((Object error) {
          if (token == _token) _onPlaybackError(error);
        }),
      );
    } catch (_) {
      if (token != _token) return;
      error = 'Audio unavailable. Check your internet connection and retry.';
      loading = false;
      playing = false;
      notifyListeners();
    }
  }

  /// Tap on a verse: play it, pause it, or resume it. Continues to the next
  /// verses until the end of the surah.
  Future<void> toggleVerse(int s, int v, int totalVerses) async {
    if (isCurrent(s, v)) {
      if (error != null) {
        await retry();
        return;
      }
      final p = _player;
      if (p == null) return;
      try {
        if (playing) {
          await p.pause();
          await _finishListeningSegment();
        } else if (!loading) {
          unawaited(
            p.play().catchError((Object error) {
              _onPlaybackError(error);
            }),
          );
        }
      } catch (error) {
        _onPlaybackError(error);
      }
      return;
    }
    _total = totalVerses;
    await _play(s, v);
  }

  Future<void> playSurah(int s, int totalVerses) async {
    _total = totalVerses;
    await _play(s, 1);
  }

  Future<void> retry() async {
    final s = surah, v = verse;
    if (s == null || v == null) return;
    await _play(s, v);
  }

  Future<void> setSpeed(double value) async {
    speed = value;
    notifyListeners();
    final p = _player;
    if (p == null) return;
    try {
      await p.setSpeed(value);
    } catch (_) {
      error = 'Could not change playback speed. Please retry.';
      notifyListeners();
    }
  }

  Future<void> stop() async {
    await _finishListeningSegment();
    _token++;
    try {
      await _player?.stop();
    } catch (_) {}
    surah = null;
    verse = null;
    playing = false;
    loading = false;
    position = Duration.zero;
    duration = null;
    error = null;
    notifyListeners();
  }

  Future<void> setReciter(Reciter r) async {
    reciter = r;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kReciter, r.id);
    } catch (_) {}
    final s = surah, v = verse; // restart current verse with the new voice
    if (s != null && v != null) await _play(s, v);
  }

  Future<void> retryListeningSync() => _flushPendingListening();

  void _startListeningSegment(int currentSurah) {
    _listeningSurah = currentSurah;
    if (!_listeningStopwatch.isRunning) _listeningStopwatch.start();
    _listeningTimer ??= Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(_flushListeningSegment(resume: true)),
    );
  }

  Future<void> _finishListeningSegment() async {
    _listeningTimer?.cancel();
    _listeningTimer = null;
    await _flushListeningSegment(resume: false);
    _listeningSurah = null;
  }

  Future<void> _flushListeningSegment({required bool resume}) async {
    final currentSurah = _listeningSurah;
    final seconds = _listeningStopwatch.elapsed.inSeconds;
    _listeningStopwatch
      ..stop()
      ..reset();
    if (currentSurah != null && seconds > 0) {
      _pendingListening.add(
        _ListeningChunk(
          ApiStudentService.createSessionId(),
          currentSurah,
          seconds,
        ),
      );
    }

    if (resume && playing && currentSurah != null) {
      _startListeningSegment(currentSurah);
    }
    await _flushPendingListening();
  }

  Future<void> _flushPendingListening() async {
    if (_flushingListening) return;
    _flushingListening = true;
    try {
      while (_pendingListening.isNotEmpty) {
        final chunk = _pendingListening.first;
        try {
          await ApiStudentService.instance.recordListeningSession(
            sessionId: chunk.sessionId,
            surahNumber: chunk.surah,
            durationSeconds: chunk.seconds,
          );
          _pendingListening.removeAt(0);
          if (activitySyncError != null) {
            activitySyncError = null;
            notifyListeners();
          }
        } catch (error) {
          debugPrint('Could not sync signed-in listening activity: $error');
          activitySyncError = 'Listening activity could not sync.';
          notifyListeners();
          break;
        }
      }
    } finally {
      _flushingListening = false;
    }
  }
}
