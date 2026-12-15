import 'package:flutter/material.dart';

import '../../data/quran_data.dart';
import '../../models/surah.dart';
import '../../theme/app_theme.dart';

class SurahListScreen extends StatefulWidget {
  const SurahListScreen({
    super.key,
    required this.onSelectSurah,
    this.onNavigateBackToHome,
  });

  final ValueChanged<Surah> onSelectSurah;
  final VoidCallback? onNavigateBackToHome;

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _selectedFilter = 'All'; // 'All', 'Meccan', 'Medinan'

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<Surah> get _filteredSurahs {
    final query = _searchController.text.trim().toLowerCase();

    return QuranData.surahs.where((surah) {
      final matchesFilter = _selectedFilter == 'All' ||
          (_selectedFilter == 'Meccan' && surah.isMeccan) ||
          (_selectedFilter == 'Medinan' && surah.isMedinan);

      final matchesSearch = query.isEmpty ||
          surah.englishName.toLowerCase().contains(query) ||
          surah.englishMeaning.toLowerCase().contains(query) ||
          surah.arabicName.contains(query) ||
          surah.number.toString() == query;

      return matchesFilter && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isDesktop = constraints.maxWidth >= 768;
        final filteredList = _filteredSurahs;

        return Scaffold(
          backgroundColor: AppTheme.warmCream,
          appBar: isDesktop
              ? null
              : AppBar(
                  backgroundColor: AppTheme.warmCream,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  title: const Text(
                    'Al-Quran',
                    style: TextStyle(
                      color: AppTheme.forestGreen,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Search Surah',
                      onPressed: () {
                        _searchFocusNode.requestFocus();
                      },
                      icon: const Icon(
                        Icons.search_rounded,
                        color: AppTheme.forestGreen,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
          body: SafeArea(
            top: isDesktop,
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 32 : 16,
                    vertical: isDesktop ? 20 : 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isDesktop) ...[
                        _buildHeader(isDesktop: true),
                        const SizedBox(height: 20),
                      ],

                      // Hero Header Banner
                      _buildHeroBanner(isDesktop: isDesktop),

                      const SizedBox(height: 20),

                      // Search Bar & Filter Chips
                      _buildSearchAndFilters(isDesktop: isDesktop),

                      const SizedBox(height: 16),

                      // Section Title & Result Count
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 22,
                            decoration: BoxDecoration(
                              color: AppTheme.softGold,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Surah Index',
                              style: TextStyle(
                                color: AppTheme.textDark,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            '${filteredList.length} Surahs',
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Surah List Grid / ListView
                      Expanded(
                        child: filteredList.isEmpty
                            ? _buildEmptyState()
                            : _buildSurahList(filteredList, isDesktop: isDesktop),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader({required bool isDesktop}) {
    return Row(
      children: [
        const Icon(
          Icons.menu_book_rounded,
          color: AppTheme.forestGreen,
          size: 32,
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Al-Quran Al-Kareem',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            Text(
              'Read and recite the Holy Quran',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroBanner({required bool isDesktop}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isDesktop ? 28 : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.forestGreen,
            Color(0xFF0F3628),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.forestGreen.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppTheme.softGold,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'READ & MEDITATE',
                        style: TextStyle(
                          color: AppTheme.softGold,
                          fontSize: 11,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Explore All 114 Surahs',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isDesktop ? 26 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Select any Surah to begin reading with Tajweed & guidance.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.softGold.withValues(alpha: 0.5),
              ),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              size: 44,
              color: AppTheme.softGold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters({required bool isDesktop}) {
    final searchInput = TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(
        color: AppTheme.textDark,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: 'Search by Surah name, number, or meaning...',
        hintStyle: const TextStyle(
          color: AppTheme.textMuted,
          fontSize: 13,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppTheme.forestGreen,
          size: 20,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE5E1D6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE5E1D6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppTheme.forestGreen,
            width: 1.5,
          ),
        ),
      ),
    );

    const filterCategories = ['All', 'Meccan', 'Medinan'];

    final filterChips = Row(
      mainAxisSize: MainAxisSize.min,
      children: filterCategories.map((category) {
        final bool selected = _selectedFilter == category;

        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(category),
            selected: selected,
            onSelected: (_) {
              setState(() {
                _selectedFilter = category;
              });
            },
            showCheckmark: false,
            labelStyle: TextStyle(
              color: selected ? Colors.white : AppTheme.textDark,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            selectedColor: AppTheme.forestGreen,
            backgroundColor: Colors.white,
            side: BorderSide(
              color: selected ? AppTheme.forestGreen : const Color(0xFFE5E1D6),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          ),
        );
      }).toList(),
    );

    if (isDesktop) {
      return Row(
        children: [
          Expanded(child: searchInput),
          const SizedBox(width: 16),
          filterChips,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        searchInput,
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: filterChips,
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 52,
              color: AppTheme.textMuted,
            ),
            const SizedBox(height: 16),
            const Text(
              'No Surah Found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Try searching with a different Surah name or clearing filters.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _selectedFilter = 'All';
                });
              },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reset Search & Filters'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSurahList(List<Surah> surahs, {required bool isDesktop}) {
    if (isDesktop) {
      return GridView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 3.4,
          crossAxisSpacing: 16,
          mainAxisSpacing: 12,
        ),
        itemCount: surahs.length,
        itemBuilder: (context, index) {
          final surah = surahs[index];
          return _SurahCard(
            surah: surah,
            onTap: () => widget.onSelectSurah(surah),
          );
        },
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: surahs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final surah = surahs[index];
        return _SurahCard(
          surah: surah,
          onTap: () => widget.onSelectSurah(surah),
        );
      },
    );
  }
}

class _SurahCard extends StatelessWidget {
  const _SurahCard({
    required this.surah,
    required this.onTap,
  });

  final Surah surah;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFFE8E4D9),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // Surah Number Badge
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.warmCream,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.softGold.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  '${surah.number}',
                  style: const TextStyle(
                    color: AppTheme.forestGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),

              const SizedBox(width: 14),

              // English Name & Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      surah.englishName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        Text(
                          surah.englishMeaning,
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const Text(
                          '•',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          '${surah.ayahCount} Ayahs',
                          style: const TextStyle(
                            color: AppTheme.forestGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Revelation Tag & Arabic Name
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    surah.arabicName,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      color: AppTheme.forestGreen,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: surah.isMeccan
                          ? AppTheme.softGold.withValues(alpha: 0.15)
                          : AppTheme.forestGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      surah.revelationType.toUpperCase(),
                      style: TextStyle(
                        color: surah.isMeccan
                            ? const Color(0xFF99752C)
                            : AppTheme.forestGreen,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
