import 'package:flutter/material.dart';

import '../models/event.dart';
import '../services/event_service.dart';

class StudentHomeScreen extends StatefulWidget {
  final String? authToken;
  final String? userDisplayName;
  final String? universityName;
  final ValueChanged<Event>? onEventSelected;

  const StudentHomeScreen({
    super.key,
    this.authToken,
    this.userDisplayName,
    this.universityName,
    this.onEventSelected,
  });

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  static const Color _primaryColor = Color(0xFF545D96);
  static const Color _backgroundColor = Color(0xFFF5F3FC);
  static const Color _cardColor = Color(0xFFFCFAFF);
  static const Color _textColor = Color(0xFF20212A);
  static const Color _borderColor = Color(0xFFD7D3E2);
  static const Color _successColor = Color(0xFF1F7A4C);

  static const List _categories = [
    {'key': 'All', 'label': 'Tümü'},
    {'key': 'Technology', 'label': 'Teknoloji'},
    {'key': 'Career', 'label': 'Kariyer'},
    {'key': 'Education', 'label': 'Eğitim'},
    {'key': 'Entrepreneurship', 'label': 'Girişimcilik'},
    {'key': 'Culture & Art', 'label': 'Kültür & Sanat'},
    {'key': 'Sports', 'label': 'Spor'},
    {'key': 'Social', 'label': 'Sosyal'},
  ];

  static const Map _quickFilterLabels = {
    'all': 'Tüm Etkinlikler',
    'nearest': 'En Yakın Tarih',
    'available': 'Kontenjanı Açık',
    'registered': 'Kayıt Olduklarım',
  };

  final TextEditingController _searchController = TextEditingController();

  final List _events = [];
  int _selectedNavIndex = 0;
  String _selectedCategoryKey = 'All';
  String _searchQuery = '';
  String _quickFilter = 'all';
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _loadEvents();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _normalizeText(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  String _normalizeText(String input) {
    final lower = input.trim().toLowerCase();
    return lower
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');
  }

  void _resetAllFilters() {
    setState(() {
      _selectedCategoryKey = 'All';
      _quickFilter = 'all';
      _searchController.clear();
      _searchQuery = '';
    });
  }

  bool get _hasActiveFilters {
    return _selectedCategoryKey != 'All' ||
        _quickFilter != 'all' ||
        _searchQuery.isNotEmpty;
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final fetchedEvents = await EventService.fetchEvents(
        token: widget.authToken,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _events
          ..clear()
          ..addAll(fetchedEvents);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '').trim();
        _isLoading = false;
      });
    }
  }

  Event? get _nextRegisteredEvent {
    final registered = _events.where((event) {
      final status = (event.myRegistrationStatus ?? '').toUpperCase();
      return status == 'REGISTERED' || status == 'APPROVED';
    }).toList();

    if (registered.isEmpty) {
      return null;
    }

    registered.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    return registered.first as Event;
  }

  bool _matchesSelectedCategory(Event event, String key, String label) {
    if (key == 'All') {
      return true;
    }

    final normKey = _normalizeText(key);
    final normLabel = _normalizeText(label);
    final normTitle = _normalizeText(event.title);
    final normClub = _normalizeText(event.clubName);
    final normDesc = _normalizeText(event.description);

    if (normTitle.contains(normKey) ||
        normTitle.contains(normLabel) ||
        normClub.contains(normKey) ||
        normClub.contains(normLabel)) {
      return true;
    }

    return normDesc.contains(normKey) || normDesc.contains(normLabel);
  }

  List get _filteredEvents {
    final selectedItem = _categories.firstWhere(
      (item) => item['key'] == _selectedCategoryKey,
      orElse: () => _categories.first,
    );
    final selectedLabel = selectedItem['label'].toString();

    final filtered = _events.where((event) {
      if (!_matchesSelectedCategory(
        event,
        _selectedCategoryKey,
        selectedLabel,
      )) {
        return false;
      }

      if (_quickFilter == 'available') {
        final hasQuota = event.capacity == null ||
            (event.remainingCapacity != null && event.remainingCapacity! > 0);
        if (!hasQuota) {
          return false;
        }
      } else if (_quickFilter == 'registered') {
        final status = (event.myRegistrationStatus ?? '').toUpperCase();
        if (status != 'REGISTERED' && status != 'APPROVED') {
          return false;
        }
      }

      if (_searchQuery.isEmpty) {
        return true;
      }

      final haystack = _normalizeText(
        '${event.title} ${event.clubName} ${event.description} '
        '${event.location} ${event.universityName}',
      );
      return haystack.contains(_searchQuery);
    }).toList();

    if (_quickFilter == 'nearest') {
      filtered.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    }

    return filtered;
  }

  String _formatDateTime(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$day.$month.${dateTime.year} • $hour:$minute';
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Etkinlikleri Filtrele',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _textColor,
                ),
              ),
              const SizedBox(height: 12),
              _buildFilterOption(
                sheetContext: sheetContext,
                value: 'all',
                icon: Icons.apps_rounded,
                title: 'Tüm Etkinlikler',
              ),
              _buildFilterOption(
                sheetContext: sheetContext,
                value: 'nearest',
                icon: Icons.schedule_rounded,
                title: 'Tarihe Göre En Yakın',
              ),
              _buildFilterOption(
                sheetContext: sheetContext,
                value: 'available',
                icon: Icons.event_seat_outlined,
                title: 'Kontenjanı Bulunan Etkinlikler',
              ),
              _buildFilterOption(
                sheetContext: sheetContext,
                value: 'registered',
                icon: Icons.check_circle_outline_rounded,
                title: 'Kayıt Olduğum Etkinlikler',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterOption({
    required BuildContext sheetContext,
    required String value,
    required IconData icon,
    required String title,
  }) {
    final isSelected = _quickFilter == value;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        icon,
        color: isSelected ? _primaryColor : _textColor.withValues(alpha: 0.7),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? _primaryColor : _textColor,
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_rounded, color: _primaryColor)
          : null,
      onTap: () {
        setState(() {
          _quickFilter = value;
        });
        Navigator.of(sheetContext).pop();
      },
    );
  }

  void _openNotificationsSheet() {
    final upcoming = _nextRegisteredEvent;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bildirim Merkezi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _textColor,
                ),
              ),
              const SizedBox(height: 12),
              if (upcoming != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE7E4F5),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: _successColor,
                    ),
                  ),
                  title: Text(
                    'Kaydın onaylandı: ${upcoming.title}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(_formatDateTime(upcoming.startDateTime)),
                )
              else
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Şu an yeni bir etkinliğin veya bildirimin yok.'),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActiveFilterSummary(TextTheme textTheme) {
    final selectedLabel = _categories
        .firstWhere(
          (item) => item['key'] == _selectedCategoryKey,
          orElse: () => _categories.first,
        )['label']
        .toString();

    final activeTags = <String>[];
    if (_selectedCategoryKey != 'All') {
      activeTags.add('Kategori: $selectedLabel');
    }
    if (_quickFilter != 'all') {
      activeTags.add(_quickFilterLabels[_quickFilter]?.toString() ?? _quickFilter);
    }
    if (_searchQuery.isNotEmpty) {
      activeTags.add('Arama: "${_searchController.text.trim()}"');
    }

    if (activeTags.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: activeTags
                    .map(
                      (tag) => Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          tag,
                          style: textTheme.labelSmall?.copyWith(
                            color: _primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          TextButton(
            onPressed: _resetAllFilters,
            child: const Text(
              'Temizle',
              style: TextStyle(
                color: _primaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabPlaceholder({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _borderColor),
          ),
          child: Column(
            children: [
              Icon(icon, size: 42, color: _primaryColor),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _textColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: _textColor.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  setState(() {
                    _selectedNavIndex = 0;
                  });
                },
                style: FilledButton.styleFrom(backgroundColor: _primaryColor),
                child: const Text('Ana Sayfaya Dön'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHomeBody(TextTheme textTheme) {
    final visibleEvents = _filteredEvents;
    final upcomingEvent = _nextRegisteredEvent;

    return RefreshIndicator(
      color: _primaryColor,
      onRefresh: _loadEvents,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: _textColor),
                  decoration: InputDecoration(
                    hintText: 'Etkinlik, kulüp, tür veya konum ara...',
                    hintStyle:
                        TextStyle(color: _textColor.withValues(alpha: 0.56)),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _primaryColor,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () => _searchController.clear(),
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                    filled: true,
                    fillColor: _cardColor,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide:
                          const BorderSide(color: _primaryColor, width: 1.8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _openFilterSheet,
                child: Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: _quickFilter == 'all' ? _cardColor : _primaryColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color:
                          _quickFilter == 'all' ? _borderColor : _primaryColor,
                    ),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    color: _quickFilter == 'all' ? _primaryColor : Colors.white,
                  ),
                ),
              ),
            ],
          ),
          if (!_isLoading && upcomingEvent != null) ...[
            const SizedBox(height: 16),
            _UpcomingEventBanner(
              event: upcomingEvent,
              formattedDate: _formatDateTime(upcomingEvent.startDateTime),
              onTap: () => widget.onEventSelected?.call(upcomingEvent),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Etkinlikleri Keşfet',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: _textColor,
                ),
              ),
              if (_hasActiveFilters)
                TextButton(
                  onPressed: _resetAllFilters,
                  child: const Text(
                    'Tümünü gör →',
                    style: TextStyle(
                      color: _primaryColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final key = category['key'].toString();
                final label = category['label'].toString();
                final isSelected = _selectedCategoryKey == key;

                return ChoiceChip(
                  label: Text(label),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategoryKey = key;
                    });
                  },
                  selectedColor: _primaryColor,
                  backgroundColor: _cardColor,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : _textColor,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(99),
                    side: BorderSide(
                      color: isSelected ? _primaryColor : _borderColor,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          _buildActiveFilterSummary(textTheme),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: CircularProgressIndicator(color: _primaryColor),
              ),
            )
          else if (_errorMessage != null)
            _buildErrorState(textTheme)
          else if (visibleEvents.isEmpty)
            _buildEmptyState(textTheme)
          else
            ...visibleEvents.map(
              (event) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _StudentEventCard(
                  event: event as Event,
                  formattedDate: _formatDateTime(event.startDateTime),
                  onTap: () => widget.onEventSelected?.call(event),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _currentAppBarTitle(String greeting) {
    switch (_selectedNavIndex) {
      case 1:
        return 'Keşfet';
      case 2:
        return 'Etkinliklerim';
      case 3:
        return 'Kulüpler';
      case 4:
        return 'Profilim';
      case 0:
      default:
        return 'Merhaba, $greeting 👋';
    }
  }

  Widget _buildActiveTabContent(TextTheme textTheme) {
    switch (_selectedNavIndex) {
      case 1:
        return _buildTabPlaceholder(
          icon: Icons.explore_outlined,
          title: 'Keşfet',
          subtitle:
              'Kampüsteki popüler kulüpleri ve öne çıkan etkinlikleri keşfetme alanı.',
        );
      case 2:
        return _buildTabPlaceholder(
          icon: Icons.calendar_today_outlined,
          title: 'Etkinliklerim',
          subtitle:
              'Kayıt olduğun ve yaklaşan kampüs etkinliklerinin listeleneceği alan.',
        );
      case 3:
        return _buildTabPlaceholder(
          icon: Icons.groups_outlined,
          title: 'Kulüpler',
          subtitle:
              'Üniversite kulüplerini inceleyip takip edebileceğin bölüm.',
        );
      case 4:
        return _buildTabPlaceholder(
          icon: Icons.person_outline_rounded,
          title: 'Profilim',
          subtitle:
              'Öğrenci bilgilerini ve hesap tercihlerini yöneteceğin ekran.',
        );
      case 0:
      default:
        return _buildHomeBody(textTheme);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final upcomingEvent = _nextRegisteredEvent;
    final greeting = (widget.userDisplayName != null &&
            widget.userDisplayName!.trim().isNotEmpty)
        ? widget.userDisplayName!.trim()
        : 'Öğrenci';

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _currentAppBarTitle(greeting),
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: _textColor,
              ),
            ),
            if (_selectedNavIndex == 0 &&
                widget.universityName != null &&
                widget.universityName!.trim().isNotEmpty)
              Text(
                widget.universityName!.trim(),
                style: textTheme.labelSmall?.copyWith(
                  color: _textColor.withValues(alpha: 0.72),
                ),
              ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  onPressed: _openNotificationsSheet,
                  tooltip: 'Bildirimler',
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: _textColor,
                  ),
                ),
                if (upcomingEvent != null)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: _primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: _buildActiveTabContent(textTheme),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedNavIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedNavIndex = index;
          });
        },
        backgroundColor: _cardColor,
        indicatorColor: _primaryColor.withValues(alpha: 0.14),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: _primaryColor),
            label: 'Ana Sayfa',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded, color: _primaryColor),
            label: 'Keşfet',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon:
                Icon(Icons.calendar_today_rounded, color: _primaryColor),
            label: 'Etkinliklerim',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded, color: _primaryColor),
            label: 'Kulüpler',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: _primaryColor),
            label: 'Profilim',
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 36,
            color: _primaryColor,
          ),
          const SizedBox(height: 10),
          Text(
            'Etkinlikler yüklenemedi',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage ?? 'Beklenmeyen bir hata oluştu.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _loadEvents,
            style: FilledButton.styleFrom(backgroundColor: _primaryColor),
            child: const Text('Tekrar Dene'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.event_available_outlined,
            size: 40,
            color: _primaryColor,
          ),
          const SizedBox(height: 10),
          Text(
            'Gösterilecek etkinlik bulunamadı',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Farklı bir kategori seçebilir veya arama ifadesini değiştirebilirsin.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
          if (_hasActiveFilters) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: _resetAllFilters,
              style: OutlinedButton.styleFrom(
                foregroundColor: _primaryColor,
                side: const BorderSide(color: _primaryColor),
              ),
              child: const Text('Filtreleri Sıfırla'),
            ),
          ],
        ],
      ),
    );
  }
}

class _UpcomingEventBanner extends StatelessWidget {
  final Event event;
  final String formattedDate;
  final VoidCallback? onTap;

  const _UpcomingEventBanner({
    required this.event,
    required this.formattedDate,
    this.onTap,
  });

  static const Color _primaryColor = Color(0xFF545D96);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: _primaryColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Yaklaşan Etkinliğin',
                    style: textTheme.labelMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.86),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'KAYITLISIN',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                event.title,
                style: textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$formattedDate • ${event.location}',
                style: textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Etkinliği görüntüle →',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentEventCard extends StatelessWidget {
  final Event event;
  final String formattedDate;
  final VoidCallback? onTap;

  const _StudentEventCard({
    required this.event,
    required this.formattedDate,
    this.onTap,
  });

  static const Color _primaryColor = Color(0xFF545D96);
  static const Color _cardColor = Color(0xFFFCFAFF);
  static const Color _textColor = Color(0xFF20212A);
  static const Color _borderColor = Color(0xFFD7D3E2);
  static const Color _successColor = Color(0xFF1F7A4C);
  static const Color _warningColor = Color(0xFFB55A18);

  String _localizeRegistrationStatus(String status) {
    switch (status.toUpperCase()) {
      case 'REGISTERED':
      case 'APPROVED':
        return 'KAYITLISIN';
      case 'PENDING':
        return 'ONAY BEKLİYOR';
      case 'CANCELLED':
        return 'İPTAL EDİLDİ';
      default:
        return status;
    }
  }

  bool _isRegistered(String status) {
    final normalized = status.toUpperCase();
    return normalized == 'REGISTERED' || normalized == 'APPROVED';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rawStatus = event.myRegistrationStatus ?? '';
    final hasStatus = rawStatus.isNotEmpty;
    final registered = _isRegistered(rawStatus);
    final quotaText = event.capacity != null
        ? 'Kontenjan: ${event.registeredCount} / ${event.capacity}'
        : 'Kontenjan: Sınırsız';

    final remaining = event.remainingCapacity;
    final isFull = event.capacity != null && remaining != null && remaining <= 0;
    final isLowQuota =
        !isFull && remaining != null && remaining > 0 && remaining <= 5;

    return Material(
      color: _cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (event.coverImageUrl.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    event.coverImageUrl,
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      event.clubName.isNotEmpty
                          ? event.clubName
                          : 'Kampüs Kulübü',
                      style: textTheme.labelLarge?.copyWith(
                        color: _primaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (hasStatus)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: registered
                            ? _successColor.withValues(alpha: 0.12)
                            : _primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (registered) ...[
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: _successColor,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            _localizeRegistrationStatus(rawStatus),
                            style: textTheme.labelSmall?.copyWith(
                              color: registered ? _successColor : _primaryColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                event.title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: _textColor,
                ),
              ),
              if (event.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  event.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: _textColor.withValues(alpha: 0.76),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _InfoPill(
                    icon: Icons.people_outline_rounded,
                    label: quotaText,
                  ),
                  if (isFull)
                    _InfoPill(
                      icon: Icons.block_rounded,
                      label: 'Kontenjan Doldu',
                      tintColor: _warningColor,
                    )
                  else if (isLowQuota)
                    _InfoPill(
                      icon: Icons.bolt_rounded,
                      label: 'Son $remaining Yer!',
                      tintColor: _warningColor,
                    ),
                  if (event.universityName.isNotEmpty)
                    _InfoPill(
                      icon: Icons.school_outlined,
                      label: event.universityName,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: _primaryColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formattedDate,
                    style: textTheme.labelMedium?.copyWith(
                      color: _textColor.withValues(alpha: 0.8),
                    ),
                  ),
                  const Spacer(),
                  if (event.location.isNotEmpty) ...[
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: _primaryColor,
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        event.location,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelMedium?.copyWith(
                          color: _textColor.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Etkinlik detayları →',
                  style: TextStyle(
                    color: _primaryColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? tintColor;

  const _InfoPill({
    required this.icon,
    required this.label,
    this.tintColor,
  });

  static const Color _primaryColor = Color(0xFF545D96);
  static const Color _textColor = Color(0xFF20212A);

  @override
  Widget build(BuildContext context) {
    final accent = tintColor ?? _primaryColor;
    final labelStyleColor = tintColor ?? _textColor.withValues(alpha: 0.84);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: accent),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: labelStyleColor,
            ),
          ),
        ],
      ),
    );
  }
}