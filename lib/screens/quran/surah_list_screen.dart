import 'package:flutter/material.dart';

import '../../models/quran_models.dart';
import '../../services/quran_repository.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';
import '../auth/guest_login_prompt.dart';
import '../about/quran_sources_screen.dart';
import 'bookmarks_screen.dart';
import 'surah_reader_screen.dart';
import 'verse_search_screen.dart';

/// "Quran" tab: all 114 surahs with text search and revelation filters.
class SurahListScreen extends StatefulWidget {
  const SurahListScreen({super.key});

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

enum _RevelationFilter { all, makki, madani }

class _SurahListScreenState extends State<SurahListScreen> {
  late Future<List<Surah>> _future;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _query = '';
  _RevelationFilter _revelationFilter = _RevelationFilter.all;

  @override
  void initState() {
    super.initState();
    _future = QuranRepository.instance.load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _retry() {
    setState(() {
      _future = QuranRepository.instance.load();
    });
  }

  bool _matches(Surah surah) {
    final query = _query.trim().toLowerCase();
    final type = surah.revelationType.toLowerCase();
    final matchesFilter = switch (_revelationFilter) {
      _RevelationFilter.all => true,
      _RevelationFilter.makki => type == 'meccan',
      _RevelationFilter.madani => type == 'medinan',
    };
    if (!matchesFilter) return false;
    if (query.isEmpty) return true;

    return surah.number.toString() == query ||
        surah.transliteration.toLowerCase().contains(query) ||
        surah.englishMeaning.toLowerCase().contains(query) ||
        surah.arabicName.contains(_query.trim());
  }

  void _open(Surah surah) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SurahReaderScreen(surah: surah)),
    );
  }

  void _openVerseSearch() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const VerseSearchScreen()));
  }

  Future<void> _openBookmarks() async {
    if (!await requireSignedIn(context) || !mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const BookmarksScreen()),
    );
  }

  void _openSources() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const QuranSourcesScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'The Holy Quran',
          style: TextStyle(
            fontFamily: 'CormorantGaramond',
            fontWeight: FontWeight.w700,
            fontSize: 24,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Focus Surah search',
            icon: const Icon(Icons.search),
            onPressed: () => _searchFocus.requestFocus(),
          ),
          PopupMenuButton<String>(
            tooltip: 'More Quran actions',
            onSelected: (action) {
              switch (action) {
                case 'verse_search':
                  _openVerseSearch();
                case 'bookmarks':
                  _openBookmarks();
                case 'sources':
                  _openSources();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'verse_search',
                child: ListTile(
                  leading: Icon(Icons.manage_search),
                  title: Text('Search verses'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'bookmarks',
                child: ListTile(
                  leading: Icon(Icons.bookmarks_outlined),
                  title: Text('Bookmarks'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'sources',
                child: ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Sources and licenses'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: FutureBuilder<List<Surah>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 12),
                    const Text('Could not load the Quran data.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _retry,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final surahs = snapshot.data!.where(_matches).toList();
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocus,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search Surah...',
                        prefixIcon: const Icon(
                          Icons.search,
                          color: AppColors.muted,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.gold),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.gold,
                            width: 1.2,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.emerald,
                            width: 1.6,
                          ),
                        ),
                      ),
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        for (final filter in _RevelationFilter.values) ...[
                          if (filter != _RevelationFilter.all)
                            const SizedBox(width: 8),
                          Expanded(child: _filterChip(filter)),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Text(
                      '${surahs.length} Surahs',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: surahs.isEmpty
                        ? const Center(
                            child: Text(
                              'No Surah found',
                              style: TextStyle(color: AppColors.muted),
                            ),
                          )
                        : ListenableBuilder(
                            listenable: UserStateService.instance,
                            builder: (context, _) {
                              final lastRead =
                                  UserStateService.instance.lastSurah;
                              return ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  16,
                                ),
                                itemCount: surahs.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final surah = surahs[index];
                                  final current = surah.number == lastRead;
                                  return _SurahCard(
                                    surah: surah,
                                    isLastRead: current,
                                    onTap: () => _open(surah),
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _filterChip(_RevelationFilter filter) {
    final selected = _revelationFilter == filter;
    final label = switch (filter) {
      _RevelationFilter.all => 'All',
      _RevelationFilter.makki => 'Makki',
      _RevelationFilter.madani => 'Madani',
    };
    return SizedBox(
      height: 42,
      child: ChoiceChip(
        label: SizedBox(
          width: double.infinity,
          child: Text(label, textAlign: TextAlign.center),
        ),
        selected: selected,
        showCheckmark: false,
        side: BorderSide(color: selected ? AppColors.emerald : AppColors.gold),
        backgroundColor: AppColors.ivoryLight,
        selectedColor: AppColors.emerald,
        labelStyle: TextStyle(
          color: selected ? AppColors.ivoryLight : AppColors.ink,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _revelationFilter = filter),
      ),
    );
  }
}

class _SurahCard extends StatelessWidget {
  final Surah surah;
  final bool isLastRead;
  final VoidCallback onTap;

  const _SurahCard({
    required this.surah,
    required this.isLastRead,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final label = surah.revelationType.toLowerCase() == 'medinan'
        ? 'Madani'
        : 'Makki';
    return Material(
      color: AppColors.ivoryLight,
      elevation: 2,
      shadowColor: AppColors.ink.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Row(
            children: [
              StarBadge(label: '${surah.number}', size: 42),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      surah.transliteration,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${surah.totalVerses} Ayahs • $label',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    if (isLastRead)
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Text(
                          'Last read',
                          style: TextStyle(
                            color: AppColors.gold,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                flex: 3,
                child: Text(
                  surah.arabicName,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'AmiriQuran',
                    fontSize: 24,
                    color: AppColors.emerald,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
