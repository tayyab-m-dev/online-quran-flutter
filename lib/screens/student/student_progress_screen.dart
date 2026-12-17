import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../services/api/api_student_portal_service.dart';
import '../../theme/app_theme.dart';

class StudentProgressScreen extends StatefulWidget {
  final Future<Map<String, dynamic>> Function({
    required DateTime from,
    required DateTime to,
  })?
  loadProgress;

  const StudentProgressScreen({super.key, this.loadProgress});

  @override
  State<StudentProgressScreen> createState() => _StudentProgressScreenState();
}

class _StudentProgressScreenState extends State<StudentProgressScreen> {
  late DateTime _from;
  late DateTime _to;
  Map<String, dynamic>? _progress;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final today = _dateOnly(DateTime.now());
    _to = today;
    _from = today.subtract(const Duration(days: 6));
    _load();
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final loader =
          widget.loadProgress ?? ApiStudentPortalService.instance.loadProgress;
      final result = await loader(from: _from, to: _to);
      if (!mounted) return;
      setState(() {
        _progress = result;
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

  Future<void> _selectRange() async {
    final today = _dateOnly(DateTime.now());
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 5),
      lastDate: today,
      initialDateRange: DateTimeRange(start: _from, end: _to),
      helpText: 'Select a progress date range',
    );
    if (range == null || !mounted) return;
    final selectedDays =
        DateTime.utc(range.end.year, range.end.month, range.end.day)
            .difference(
              DateTime.utc(
                range.start.year,
                range.start.month,
                range.start.day,
              ),
            )
            .inDays;
    if (selectedDays > 365) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a range of 366 days or less.')),
      );
      return;
    }
    setState(() {
      _from = range.start;
      _to = range.end;
    });
    await _load();
  }

  String _dateLabel(DateTime date) => '${date.day}/${date.month}/${date.year}';

  String _duration(dynamic secondsValue) {
    final seconds = _number(secondsValue).round();
    if (seconds >= 3600) {
      final hours = seconds ~/ 3600;
      final minutes = (seconds % 3600) ~/ 60;
      return '${hours}h ${minutes}m';
    }
    return '${seconds ~/ 60}m';
  }

  int _number(dynamic value) => value is num ? value.toInt() : 0;

  double _decimal(dynamic value) => value is num ? value.toDouble() : 0;

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  List<Map<String, dynamic>> _list(dynamic value) {
    if (value is! List) return [];
    return value.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('My Progress'),
        actions: [
          IconButton(
            tooltip: 'Choose date range',
            onPressed: _loading ? null : _selectRange,
            icon: const Icon(Icons.date_range_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.emerald),
            )
          : _error != null
          ? _errorState()
          : _progress == null
          ? _errorState()
          : _content(_progress!),
    );
  }

  Widget _errorState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _error ?? 'Progress data is unavailable.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );

  Widget _content(Map<String, dynamic> progress) {
    final summary = _map(progress['summary']);
    final dailyReading = _list(progress['daily_reading']);
    final weeklyListening = _list(progress['weekly_listening']);
    final readingListening = _list(progress['reading_vs_listening']);
    final courses = _list(progress['course_completion']);

    return RefreshIndicator(
      color: AppColors.emerald,
      onRefresh: _load,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Text(
                '${_dateLabel(_from)} – ${_dateLabel(_to)}',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              _summaryGrid(summary),
              const SizedBox(height: 18),
              _chartCard(
                'Daily reading',
                _number(summary['total_ayahs_read']) == 0
                    ? 'No reading activity recorded in this period.'
                    : null,
                _BarChart(
                  points: dailyReading
                      .map(
                        (row) => _ChartPoint(
                          _shortDate(row['date']),
                          _number(row['ayahs_read']).toDouble(),
                        ),
                      )
                      .toList(),
                  unit: 'ayahs',
                ),
              ),
              const SizedBox(height: 14),
              _chartCard(
                'Weekly listening',
                _number(summary['listening_seconds']) == 0
                    ? 'No listening activity recorded in this period.'
                    : null,
                _BarChart(
                  points: weeklyListening
                      .map(
                        (row) => _ChartPoint(
                          _shortDate(row['week_start']),
                          _number(row['listening_seconds']) / 60,
                        ),
                      )
                      .toList(),
                  unit: 'minutes',
                ),
              ),
              const SizedBox(height: 14),
              _chartCard(
                'Reading vs listening',
                _number(summary['reading_seconds']) == 0 &&
                        _number(summary['listening_seconds']) == 0
                    ? 'No reading or listening activity recorded in this period.'
                    : null,
                _ComparisonChart(points: readingListening),
              ),
              const SizedBox(height: 14),
              _courseCompletion(courses),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryGrid(Map<String, dynamic> summary) {
    final cards = <(String, String, IconData)>[
      (
        'Ayahs read',
        '${_number(summary['total_ayahs_read'])}',
        Icons.menu_book_rounded,
      ),
      (
        'Listening time',
        _duration(summary['listening_seconds']),
        Icons.headphones_rounded,
      ),
      (
        'Translation activity',
        '${_number(summary['translation_ayahs'])} ayahs',
        Icons.translate_rounded,
      ),
      (
        'Active streak',
        '${_number(summary['active_streak'])} days',
        Icons.local_fire_department_rounded,
      ),
      (
        'Study days',
        '${_number(summary['active_days'])}',
        Icons.calendar_month_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 700 ? 5 : 2;
        final spacing = 10.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final (label, value, icon) in cards)
              SizedBox(
                width: width,
                child: Card(
                  color: AppColors.ivoryLight,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: AppColors.emerald, size: 20),
                        const SizedBox(height: 9),
                        Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _chartCard(String title, String? emptyMessage, Widget chart) => Card(
    color: AppColors.ivoryLight,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (emptyMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Center(
                child: Text(
                  emptyMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
              ),
            )
          else
            chart,
        ],
      ),
    ),
  );

  Widget _courseCompletion(List<Map<String, dynamic>> courses) => Card(
    color: AppColors.ivoryLight,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Course completion',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (courses.isEmpty)
            const Text(
              'No active courses yet.',
              style: TextStyle(color: AppColors.muted),
            )
          else
            for (final course in courses) ...[
              Text(
                (course['title'] ?? 'Course').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: _decimal(course['progress']).clamp(0, 1).toDouble(),
                color: AppColors.emerald,
                backgroundColor: AppColors.border,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 6),
              Text(
                '${_number(course['completed_lessons'])} of '
                '${_number(course['total_lessons'])} lessons completed',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
            ],
        ],
      ),
    ),
  );

  String _shortDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    return '${date.month}/${date.day}';
  }
}

class _ChartPoint {
  final String label;
  final double value;

  const _ChartPoint(this.label, this.value);
}

class _BarChart extends StatelessWidget {
  final List<_ChartPoint> points;
  final String unit;

  const _BarChart({required this.points, required this.unit});

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(height: 100);
    }
    final maxValue = points.fold<double>(
      0,
      (maximum, point) => math.max(maximum, point.value),
    );
    final chartWidth = math
        .max(MediaQuery.sizeOf(context).width - 72, points.length * 38.0)
        .toDouble();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: chartWidth,
        height: 126,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final point in points)
              Expanded(
                child: Tooltip(
                  message: '${point.value.round()} $unit',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              height: maxValue == 0
                                  ? 2.0
                                  : 75 * point.value / maxValue,
                              decoration: BoxDecoration(
                                color: point.value == 0
                                    ? AppColors.border
                                    : AppColors.emerald,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          point.label,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ComparisonChart extends StatelessWidget {
  final List<Map<String, dynamic>> points;

  const _ComparisonChart({required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox(height: 100);
    final maxValue = points.fold<double>(0, (maximum, point) {
      final reading = (point['reading_seconds'] as num?)?.toDouble() ?? 0;
      final listening = (point['listening_seconds'] as num?)?.toDouble() ?? 0;
      return math.max(maximum, math.max(reading, listening));
    });
    final chartWidth = math
        .max(MediaQuery.sizeOf(context).width - 72, points.length * 42.0)
        .toDouble();

    return Column(
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Legend(color: AppColors.emerald, label: 'Reading'),
            SizedBox(width: 18),
            _Legend(color: AppColors.gold, label: 'Listening'),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 118,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: chartWidth,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final point in points)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          children: [
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _comparisonBar(
                                    _seconds(point['reading_seconds']),
                                    maxValue,
                                    AppColors.emerald,
                                  ),
                                  const SizedBox(width: 3),
                                  _comparisonBar(
                                    _seconds(point['listening_seconds']),
                                    maxValue,
                                    AppColors.gold,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              _shortDate(point['date']),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _comparisonBar(double value, double maxValue, Color color) =>
      Container(
        width: 10,
        height: maxValue == 0 ? 2.0 : 72 * value / maxValue,
        decoration: BoxDecoration(
          color: value == 0 ? AppColors.border : color,
          borderRadius: BorderRadius.circular(4),
        ),
      );

  double _seconds(dynamic value) => value is num ? value.toDouble() : 0;

  String _shortDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    return '${date.month}/${date.day}';
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
    ],
  );
}
