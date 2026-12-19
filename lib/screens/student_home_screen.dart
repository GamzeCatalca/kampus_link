import 'package:flutter/material.dart';

import '../models/event.dart';
import '../services/event_service.dart';
import '../services/registration_service.dart';
import 'event_detail_screen.dart';
import '../models/club.dart';
import '../services/club_service.dart';
import '../models/auth_user.dart';
import 'chat_screen.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

class StudentHomeScreen extends StatefulWidget {
  final String? authToken;
  final String? userDisplayName;
  final String? universityName;
  final AuthUser? currentUser;
  final ValueChanged<Event>? onEventSelected;
  final VoidCallback? onLogout;

  const StudentHomeScreen({
    super.key,
    this.authToken,
    this.userDisplayName,
    this.universityName,
    this.onEventSelected,
    this.onLogout,
    this.currentUser,
  });

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  DateTime _focusedCalendarDay = DateTime.now();
  DateTime? _selectedCalendarDay = DateTime.now();

  static const Color _primaryColor = Color(0xFF545D96);
  static const Color _backgroundColor = Color(0xFFF5F3FC);
  static const Color _cardColor = Color(0xFFFCFAFF);
  static const Color _textColor = Color(0xFF20212A);
  static const Color _borderColor = Color(0xFFD7D3E2);
  static const Color _successColor = Color(0xFF1F7A4C);

  static const List<Map<String, String>> _categories = [
    {'key': 'All', 'label': 'Tümü'},
    {'key': 'TECHNOLOGY', 'label': 'Teknoloji'},
    {'key': 'CAREER', 'label': 'Kariyer'},
    {'key': 'EDUCATION', 'label': 'Eğitim'},
    {'key': 'ENTREPRENEURSHIP', 'label': 'Girişimcilik'},
    {'key': 'CULTURE_ART', 'label': 'Kültür & Sanat'},
    {'key': 'SPORTS', 'label': 'Spor'},
    {'key': 'SOCIAL', 'label': 'Sosyal'},
    {'key': 'OTHER', 'label': 'Diğer'},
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
  final List<Map<String, dynamic>> _registrations = [];
  String? _registrationError;
  final List<Club> _clubs = [];
  bool _isLoadingClubs = false;
  String? _clubError;
  String _clubSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _loadEvents();
    _loadClubs();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _normalizeText(_searchController.text);
    });
  }

  Future<void> _loadClubs() async {
    if (!mounted) return;

    setState(() {
      _isLoadingClubs = true;
      _clubError = null;
    });

    try {
      final fetchedClubs = await ClubService.fetchClubs(
        token: widget.authToken,
      );

      if (!mounted) return;

      setState(() {
        _clubs
          ..clear()
          ..addAll(fetchedClubs.where((club) => club.isApproved));
        _isLoadingClubs = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _clubError = error.toString();
        _isLoadingClubs = false;
      });
    }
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
      _registrationError = null;
    });

    try {
      final fetchedEvents = await EventService.fetchEvents(
        token: widget.authToken,
      );

      List<Map<String, dynamic>> fetchedRegistrations = [];

      if (widget.authToken != null) {
        try {
          fetchedRegistrations = await RegistrationService.fetchMyRegistrations(
            token: widget.authToken!,
          );
        } catch (error) {
          _registrationError = error
              .toString()
              .replaceFirst('Exception: ', '')
              .trim();
        }
      }

      if (!mounted) return;

      setState(() {
        _events
          ..clear()
          ..addAll(fetchedEvents);

        _registrations
          ..clear()
          ..addAll(fetchedRegistrations);

        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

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

    return event.category.toUpperCase() == key.toUpperCase();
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
        final hasQuota =
            event.capacity == null ||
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
      activeTags.add(
        _quickFilterLabels[_quickFilter]?.toString() ?? _quickFilter,
      );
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
                    hintStyle: TextStyle(
                      color: _textColor.withValues(alpha: 0.56),
                    ),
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
                      borderSide: const BorderSide(
                        color: _primaryColor,
                        width: 1.8,
                      ),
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
                      color: _quickFilter == 'all'
                          ? _borderColor
                          : _primaryColor,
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
                  onTap: () => _openEventDetail(event),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDiscoverTab(TextTheme textTheme) {
    final visibleEvents = _filteredEvents;

    return RefreshIndicator(
      color: _primaryColor,
      onRefresh: _loadEvents,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            'Etkinlikleri Keşfet',
            style: textTheme.titleLarge?.copyWith(
              color: _textColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'İlgini çeken etkinlikleri ara ve keşfet.',
            style: textTheme.bodyMedium?.copyWith(
              color: _textColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: _textColor),
                  decoration: InputDecoration(
                    hintText: 'Etkinlik, kulüp veya konum ara...',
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
                      borderSide: const BorderSide(
                        color: _primaryColor,
                        width: 1.5,
                      ),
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
                      color: _quickFilter == 'all'
                          ? _borderColor
                          : _primaryColor,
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
          const SizedBox(height: 18),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final key = category['key']!;
                final label = category['label']!;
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
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Bulunan Etkinlikler',
                  style: textTheme.titleMedium?.copyWith(
                    color: _textColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${visibleEvents.length} etkinlik',
                  style: textTheme.bodySmall?.copyWith(
                    color: _textColor.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...visibleEvents.map(
              (event) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _StudentEventCard(
                  event: event,
                  formattedDate: _formatDateTime(event.startDateTime),
                  onTap: () => _openEventDetail(event),
                ),
              ),
            ),
          ],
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
        return 'Mesajlar';
      case 5:
        return 'Profilim';
      case 0:
      default:
        return 'Merhaba, $greeting 👋';
    }
  }

  Future<void> _cancelRegistration(int registrationId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kaydı İptal Et'),
        content: const Text(
          'Bu etkinliğe yaptığın kaydı iptal etmek istediğine emin misin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Kaydı İptal Et'),
          ),
        ],
      ),
    );

    if (confirmed != true || widget.authToken == null) return;

    try {
      await RegistrationService.cancelRegistration(
        registrationId: registrationId,
        token: widget.authToken!,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Etkinlik kaydın iptal edildi.')),
      );

      await _loadEvents();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('İptal işlemi başarısız: $error')));
    }
  }

  List<Event> _registeredEvents() {
    final activeRegistrations = _registrations.where((registration) {
      final status = (registration['status'] ?? '').toString().toUpperCase();
      return status == 'REGISTERED' || status == 'WAITLISTED';
    });

    final eventIds = activeRegistrations
        .map((registration) {
          return int.tryParse(registration['event']?.toString() ?? '');
        })
        .whereType<int>()
        .toSet();

    return _events
        .whereType<Event>()
        .where((event) => eventIds.contains(event.id))
        .toList();
  }

  List<Event> _eventsForCalendarDay(DateTime day) {
    final selectedDate = DateTime(day.year, day.month, day.day);

    return _registeredEvents().where((event) {
      final startDate = DateTime(
        event.startDateTime.year,
        event.startDateTime.month,
        event.startDateTime.day,
      );

      final endDate = DateTime(
        event.endDateTime.year,
        event.endDateTime.month,
        event.endDateTime.day,
      );

      return !selectedDate.isBefore(startDate) &&
          !selectedDate.isAfter(endDate);
    }).toList();
  }

  Widget _buildMyEventsTab(TextTheme textTheme) {
    final activeRegistrations = _registrations.where((registration) {
      final status = (registration['status'] ?? '').toString().toUpperCase();
      return status == 'REGISTERED' || status == 'WAITLISTED';
    }).toList();

    final selectedDay = _selectedCalendarDay ?? _focusedCalendarDay;
    final selectedDayEvents = _eventsForCalendarDay(selectedDay);

    final selectedDayRegistrations = activeRegistrations.where((registration) {
      final eventId = int.tryParse(registration['event']?.toString() ?? '');

      return eventId != null &&
          selectedDayEvents.any((event) => event.id == eventId);
    }).toList();

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_registrationError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Kayıtların yüklenemedi:\n$_registrationError',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: _primaryColor,
      onRefresh: _loadEvents,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Etkinlik Takvimim',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: _textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Kayıt olduğun etkinlikleri takvim üzerinden takip edebilirsin.',
            style: textTheme.bodyMedium?.copyWith(
              color: _textColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),

          // Takvim
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _borderColor),
            ),
            child: TableCalendar<Event>(
              locale: 'tr_TR',
              firstDay: DateTime(2020, 1, 1),
              lastDay: DateTime(2100, 12, 31),
              focusedDay: _focusedCalendarDay,
              selectedDayPredicate: (day) {
                return isSameDay(_selectedCalendarDay, day);
              },
              eventLoader: _eventsForCalendarDay,
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedCalendarDay = selectedDay;
                  _focusedCalendarDay = focusedDay;
                });
              },
              onPageChanged: (focusedDay) {
                _focusedCalendarDay = focusedDay;
              },
              headerStyle: const HeaderStyle(
                titleCentered: true,
                formatButtonVisible: false,
                leftChevronIcon: Icon(
                  Icons.chevron_left_rounded,
                  color: _primaryColor,
                ),
                rightChevronIcon: Icon(
                  Icons.chevron_right_rounded,
                  color: _primaryColor,
                ),
              ),
              calendarStyle: CalendarStyle(
                outsideDaysVisible: false,
                markersMaxCount: 3,
                markerDecoration: const BoxDecoration(
                  color: _primaryColor,
                  shape: BoxShape.circle,
                ),
                selectedDecoration: const BoxDecoration(
                  color: _primaryColor,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: _primaryColor.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                selectedTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                todayTextStyle: const TextStyle(
                  color: _textColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: TextStyle(
                  color: _textColor.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w600,
                ),
                weekendStyle: const TextStyle(
                  color: _primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          const SizedBox(height: 22),

          // Seçilen günün etkinlikleri
          Text(
            DateFormat('d MMMM yyyy', 'tr_TR').format(selectedDay),
            style: textTheme.titleMedium?.copyWith(
              color: _textColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),

          if (selectedDayRegistrations.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _borderColor),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.event_available_outlined,
                    size: 36,
                    color: _primaryColor,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    activeRegistrations.isEmpty
                        ? 'Henüz bir etkinliğe kayıt olmadın.'
                        : 'Bu tarihte kayıtlı bir etkinliğin bulunmuyor.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: _textColor.withValues(alpha: 0.75),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            ...selectedDayRegistrations.map((registration) {
              final eventId = int.tryParse(
                registration['event']?.toString() ?? '',
              );

              final registrationId = int.tryParse(
                registration['id']?.toString() ?? '',
              );

              Event? event;

              for (final item in _events) {
                if (item is Event && item.id == eventId) {
                  event = item;
                  break;
                }
              }

              if (event == null) {
                return const SizedBox.shrink();
              }

              final status = registration['status'].toString();

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _StudentEventCard(
                      event: event,
                      formattedDate: _formatDateTime(event.startDateTime),
                      onTap: () => _openEventDetail(event!),
                      registrationStatus: status,
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: registrationId == null
                            ? null
                            : () => _cancelRegistration(registrationId),
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text('Kaydı İptal Et'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),

          const SizedBox(height: 12),

          // Takvim açıklaması
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: _primaryColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Kayıtlı etkinlik bulunan günler',
                style: textTheme.bodySmall?.copyWith(
                  color: _textColor.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openEventDetail(Event event) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            EventDetailScreen(event: event, authToken: widget.authToken),
      ),
    ).then((_) {
      if (mounted) {
        _loadEvents();
      }
    });
  }

  Widget _buildProfileTab(TextTheme textTheme) {
    final user = widget.currentUser;
    final displayName =
        user?.displayName ?? widget.userDisplayName ?? 'Öğrenci';
    final email = user?.email ?? '';
    final username = user?.username ?? '';
    final university = user?.universityName ?? widget.universityName ?? '';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borderColor),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: _primaryColor.withValues(alpha: 0.12),
                child: const Icon(
                  Icons.person_rounded,
                  size: 46,
                  color: _primaryColor,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                displayName,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  color: _textColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Öğrenci Hesabı',
                style: textTheme.bodyMedium?.copyWith(
                  color: _primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (university.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  university,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: _textColor.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Hesap Bilgileri',
          style: textTheme.titleMedium?.copyWith(
            color: _textColor,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        _buildProfileInfoTile(
          icon: Icons.person_outline_rounded,
          title: 'Ad Soyad',
          value: displayName,
        ),
        _buildProfileInfoTile(
          icon: Icons.alternate_email_rounded,
          title: 'Kullanıcı Adı',
          value: username.isEmpty ? 'Belirtilmemiş' : username,
        ),
        _buildProfileInfoTile(
          icon: Icons.email_outlined,
          title: 'E-posta',
          value: email.isEmpty ? 'Belirtilmemiş' : email,
        ),
        _buildProfileInfoTile(
          icon: Icons.school_outlined,
          title: 'Üniversite',
          value: university.isEmpty ? 'Belirtilmemiş' : university,
        ),
        const SizedBox(height: 22),
        Text(
          'Hesap İşlemleri',
          style: textTheme.titleMedium?.copyWith(
            color: _textColor,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderColor),
          ),
          child: ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text(
              'Çıkış Yap',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('KampusLink hesabından güvenli çıkış yap'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _confirmLogout,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileInfoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: ListTile(
        leading: Icon(icon, color: _primaryColor),
        title: Text(
          title,
          style: const TextStyle(color: _textColor, fontSize: 12),
        ),
        subtitle: Text(
          value,
          style: const TextStyle(
            color: _textColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Çıkış Yap'),
        content: const Text('Hesabından çıkış yapmak istediğine emin misin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      widget.onLogout?.call();
    }
  }

  Widget _buildClubsTab(TextTheme textTheme) {
    final query = _normalizeText(_clubSearchQuery);

    final filteredClubs = _clubs.where((club) {
      final searchableText = _normalizeText(
        '${club.name} ${club.category} '
        '${club.universityName} ${club.description}',
      );

      return searchableText.contains(query);
    }).toList();

    return RefreshIndicator(
      color: _primaryColor,
      onRefresh: _loadClubs,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Üniversite Kulüpleri',
            style: textTheme.titleLarge?.copyWith(
              color: _textColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Üniversitendeki kulüpleri keşfet ve ilgi alanlarına uygun toplulukları incele.',
            style: textTheme.bodyMedium?.copyWith(
              color: _textColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            onChanged: (value) {
              setState(() {
                _clubSearchQuery = _normalizeText(value);
              });
            },
            decoration: InputDecoration(
              hintText: 'Kulüp, kategori veya üniversite ara...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: _primaryColor,
              ),
              filled: true,
              fillColor: _cardColor,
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
                borderSide: const BorderSide(color: _primaryColor, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 18),

          if (_isLoadingClubs)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_clubError != null)
            _buildClubError()
          else if (filteredClubs.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _borderColor),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.groups_outlined,
                    size: 42,
                    color: _primaryColor,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _clubSearchQuery.isEmpty
                        ? 'Henüz onaylanmış kulüp bulunmuyor.'
                        : 'Aramana uygun kulüp bulunamadı.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: _textColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Text(
              '${filteredClubs.length} kulüp bulundu',
              style: textTheme.labelLarge?.copyWith(
                color: _textColor.withValues(alpha: 0.7),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ...filteredClubs.map(
              (club) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _StudentClubCard(
                  club: club,
                  onTap: () => _showClubDetails(club),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveTabContent(TextTheme textTheme) {
    switch (_selectedNavIndex) {
      case 1:
        return _buildDiscoverTab(textTheme);
      case 2:
        return _buildMyEventsTab(textTheme);
      case 3:
        return _buildClubsTab(textTheme);
      case 4:
        return ChatScreen(
          authToken: widget.authToken,
          currentUserId: widget.currentUser?.id,
        );
      case 5:
        return _buildProfileTab(textTheme);
      case 0:
      default:
        return _buildHomeBody(textTheme);
    }
  }

  Widget _buildClubError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: _primaryColor,
            ),
            const SizedBox(height: 12),
            Text(
              'Kulüpler yüklenemedi:\n$_clubError',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _textColor),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loadClubs,
              style: FilledButton.styleFrom(backgroundColor: _primaryColor),
              child: const Text('Tekrar Dene'),
            ),
          ],
        ),
      ),
    );
  }

  void _showClubDetails(Club club) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _borderColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    club.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _textColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _InfoPill(
                    icon: Icons.category_outlined,
                    label: club.category,
                  ),
                  const SizedBox(height: 12),
                  if (club.universityName.isNotEmpty)
                    _InfoPill(
                      icon: Icons.school_outlined,
                      label: club.universityName,
                    ),
                  const SizedBox(height: 20),
                  const Text(
                    'Kulüp Hakkında',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _textColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    club.description.isEmpty
                        ? 'Bu kulüp için henüz açıklama eklenmemiş.'
                        : club.description,
                    style: const TextStyle(height: 1.5, color: _textColor),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final upcomingEvent = _nextRegisteredEvent;
    final greeting =
        (widget.userDisplayName != null &&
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
          IconButton(
            onPressed: widget.onLogout,
            tooltip: 'Çıkış Yap',
            icon: const Icon(Icons.logout_rounded, color: _textColor),
          ),
          const SizedBox(width: 8),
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
            selectedIcon: Icon(
              Icons.calendar_today_rounded,
              color: _primaryColor,
            ),
            label: 'Etkinliklerim',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded, color: _primaryColor),
            label: 'Kulüpler',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble_rounded, color: _primaryColor),
            label: 'Mesajlar',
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

class _StudentClubCard extends StatelessWidget {
  final Club club;
  final VoidCallback? onTap;

  const _StudentClubCard({required this.club, this.onTap});

  static const Color _primaryColor = Color(0xFF545D96);
  static const Color _cardColor = Color(0xFFFCFAFF);
  static const Color _textColor = Color(0xFF20212A);
  static const Color _borderColor = Color(0xFFD7D3E2);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                club.name,
                style: textTheme.titleMedium?.copyWith(
                  color: _textColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (club.category.isNotEmpty)
                    _InfoPill(
                      icon: Icons.category_outlined,
                      label: club.category,
                    ),
                  if (club.universityName.isNotEmpty)
                    _InfoPill(
                      icon: Icons.school_outlined,
                      label: club.universityName,
                    ),
                ],
              ),
              if (club.description.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  club.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: _textColor.withValues(alpha: 0.76),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Kulüp detayları →',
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

class _StudentEventCard extends StatelessWidget {
  final Event event;
  final String formattedDate;
  final VoidCallback? onTap;
  final String? registrationStatus;

  const _StudentEventCard({
    required this.event,
    required this.formattedDate,
    this.onTap,
    this.registrationStatus,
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
    final rawStatus = registrationStatus ?? event.myRegistrationStatus ?? '';
    final hasStatus = rawStatus.isNotEmpty;
    final registered = _isRegistered(rawStatus);
    final quotaText = event.capacity != null
        ? 'Kontenjan: ${event.registeredCount} / ${event.capacity}'
        : 'Kontenjan: Sınırsız';

    final remaining = event.remainingCapacity;
    final isFull =
        event.capacity != null && remaining != null && remaining <= 0;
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

  const _InfoPill({required this.icon, required this.label, this.tintColor});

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
