import 'package:flutter/material.dart';

import '../../services/api/api_student_portal_service.dart';
import '../../theme/app_theme.dart';

typedef StudentReadingHistoryLoader = Future<Map<String, dynamic>> Function({
  required int limit,
  String? before,
});

class StudentReadingHistoryScreen extends StatefulWidget {
  final StudentReadingHistoryLoader? loadHistory;

  const StudentReadingHistoryScreen({super.key, this.loadHistory});

  @override
  State<StudentReadingHistoryScreen> createState() =>
      _StudentReadingHistoryScreenState();
}

class _StudentReadingHistoryScreenState
    extends State<StudentReadingHistoryScreen> {
  static const int _pageSize = 20;

  List<Map<String, dynamic>> _sessions = [];
  String? _nextBefore;
  String? _error;
  String? _loadMoreError;
  bool _loading = true;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
  }

  Future<Map<String, dynamic>> _fetchPage({String? before}) {
    final loader =
        widget.loadHistory ??
        ApiStudentPortalService.instance.loadReadingHistory;
    return loader(limit: _pageSize, before: before);
  }

  List<Map<String, dynamic>> _parseSessions(dynamic value) {
    if (value is! List) {
      throw const FormatException(
        'The reading history response is incomplete.',
      );
    }

    return value.map((item) {
      if (item is! Map) {
        throw const FormatException('A reading history record is invalid.');
      }
      final session = Map<String, dynamic>.from(item);
      for (final key in [
        'id',
        'local_date',
        'surah_english_name',
        'surah_arabic_name',
      ]) {
        if (session[key] is! String) {
          throw const FormatException(
            'A reading history record is incomplete.',
          );
        }
      }
      for (final key in [
        'surah_number',
        'ayahs_read_count',
        'translation_ayahs_count',
        'duration_seconds',
      ]) {
        final number = session[key];
        if (number is! num || !number.isFinite || number < 0) {
          throw const FormatException(
            'A reading history record is incomplete.',
          );
        }
        session[key] = number.toInt();
      }
      return session;
    }).toList();
  }

  String? _parseNextBefore(dynamic value) {
    if (value == null) return null;
    if (value is! String || value.isEmpty) {
      throw const FormatException('The reading history cursor is invalid.');
    }
    return value;
  }

  String? _nextBeforeFrom(Map<String, dynamic> page) {
    if (!page.containsKey('next_before')) {
      throw const FormatException('The reading history cursor is incomplete.');
    }
    return _parseNextBefore(page['next_before']);
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _loading = true;
      _error = null;
      _loadMoreError = null;
    });
    try {
      final page = await _fetchPage();
      final sessions = _parseSessions(page['sessions']);
      final nextBefore = _nextBeforeFrom(page);
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _nextBefore = nextBefore;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final cursor = _nextBefore;
    if (cursor == null || _loadingMore) return;

    setState(() {
      _loadingMore = true;
      _loadMoreError = null;
    });
    try {
      final page = await _fetchPage(before: cursor);
      final sessions = _parseSessions(page['sessions']);
      final nextBefore = _nextBeforeFrom(page);
      if (!mounted) return;
      setState(() {
        _sessions = [..._sessions, ...sessions];
        _nextBefore = nextBefore;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadMoreError = error.toString().replaceFirst('Exception: ', '');
        _loadingMore = false;
      });
    }
  }

  int _integer(Map<String, dynamic> session, String key) =>
      (session[key] as num).toInt();

  String _duration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) return '${minutes}m ${remainingSeconds}s';
    return '${remainingSeconds}s';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.ivory,
    appBar: AppBar(title: const Text('Reading History')),
    body: _loading
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.emerald),
          )
        : _error != null
        ? _errorState()
        : _sessions.isEmpty
        ? _emptyState()
        : RefreshIndicator(
            color: AppColors.emerald,
            onRefresh: _loadFirstPage,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: _sessions.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index == _sessions.length) return _loadMoreControl();
                return _sessionCard(_sessions[index]);
              },
            ),
          ),
  );

  Widget _errorState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loadFirstPage,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );

  Widget _emptyState() => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Text(
        'No reading recorded yet.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted),
      ),
    ),
  );

  Widget _sessionCard(Map<String, dynamic> session) {
    final arabicName = session['surah_arabic_name'] as String;
    return Card(
      color: AppColors.ivoryLight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Surah ${_integer(session, 'surah_number')}: '
              '${session['surah_english_name']}',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Align(
              alignment: Alignment.centerRight,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  arabicName,
                  softWrap: true,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: AppColors.emerald,
                    fontSize: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              session['local_date'] as String,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                Text('Ayahs: ${_integer(session, 'ayahs_read_count')}'),
                Text(
                  'Translation: '
                  '${_integer(session, 'translation_ayahs_count')}',
                ),
                Text(
                  'Reading time: '
                  '${_duration(_integer(session, 'duration_seconds'))}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadMoreControl() {
    if (_nextBefore == null) return const SizedBox(height: 8);
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.emerald),
        ),
      );
    }
    if (_loadMoreError != null) {
      return Column(
        children: [
          Text(
            _loadMoreError!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          OutlinedButton(onPressed: _loadMore, child: const Text('Retry')),
        ],
      );
    }
    return Center(
      child: OutlinedButton(
        onPressed: _loadMore,
        child: const Text('Load more'),
      ),
    );
  }
}
