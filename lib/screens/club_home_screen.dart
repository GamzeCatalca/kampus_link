import 'package:flutter/material.dart';

import '../models/club.dart';
import '../models/event.dart';
import '../services/club_service.dart';
import '../services/event_service.dart';
import 'event_form_screen.dart';

class ClubHomeScreen extends StatefulWidget {
  final String? authToken;
  final String? userDisplayName;
  final String? universityName;
  final VoidCallback? onLogout;

  const ClubHomeScreen({
    super.key,
    required this.authToken,
    this.userDisplayName,
    this.universityName,
    this.onLogout,
  });

  @override
  State<ClubHomeScreen> createState() => _ClubHomeScreenState();
}

class _ClubHomeScreenState extends State<ClubHomeScreen> {
  static const Color _primaryColor = Color(0xFF545D96);
  static const Color _backgroundColor = Color(0xFFF5F3FC);
  static const Color _textColor = Color(0xFF20212A);
  static const Color _successColor = Color(0xFF1F7A4C);
  static const Color _warningColor = Color(0xFFB7791F);
  static const Color _errorColor = Color(0xFFB42318);

  List<Club> _clubs = [];
  List<Event> _events = [];

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final clubs = await ClubService.fetchMyClubs(token: widget.authToken);

      List<Event> events = [];

      // Onaylı kulüp varsa temsilcinin etkinliklerini getir.
      if (clubs.any((club) => club.isApproved)) {
        events = await EventService.fetchMyEvents(token: widget.authToken!);
      }

      if (!mounted) return;

      setState(() {
        _clubs = clubs;
        _events = events;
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

  Color _statusColor(String status) {
    switch (status) {
      case 'APPROVED':
        return _successColor;
      case 'REJECTED':
        return _errorColor;
      default:
        return _warningColor;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'APPROVED':
        return 'Onaylandı';
      case 'REJECTED':
        return 'Reddedildi';
      case 'PENDING':
        return 'Onay Bekliyor';
      default:
        return status;
    }
  }

  String _eventStatusLabel(String status) {
    switch (status) {
      case 'DRAFT':
        return 'Taslak';
      case 'PUBLISHED':
        return 'Yayında';
      case 'CANCELLED':
        return 'İptal Edildi';
      case 'COMPLETED':
        return 'Tamamlandı';
      default:
        return status;
    }
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _textColor,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: _textColor.withValues(alpha: 0.65),
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildClubCard(Club club) {
    final color = _statusColor(club.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E0ED)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _primaryColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.groups_rounded,
                  color: _primaryColor,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  club.name,
                  style: const TextStyle(
                    color: _textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _statusLabel(club.status),
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (club.category.isNotEmpty)
            Text(
              club.category,
              style: const TextStyle(
                color: _primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          if (club.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              club.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _textColor.withValues(alpha: 0.75),
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.school_outlined, size: 16, color: _primaryColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  club.universityName,
                  style: const TextStyle(color: _textColor, fontSize: 12),
                ),
              ),
            ],
          ),
          if (club.isPending) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            const Text(
              'Kulüp başvurunuz yönetici onayı bekliyor. '
              'Onaylandıktan sonra etkinlik oluşturabilirsiniz.',
              style: TextStyle(color: _warningColor, fontSize: 12, height: 1.4),
            ),
          ],
          if (club.isRejected) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            const Text(
              'Kulüp başvurunuz reddedildi. '
              'Detaylı bilgi için üniversite yöneticisiyle iletişime geçin.',
              style: TextStyle(color: _errorColor, fontSize: 12, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _publishEvent(Event event) async {
    if (widget.authToken == null) return;

    try {
      await EventService.publishEvent(
        eventId: event.id,
        token: widget.authToken!,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Etkinlik başarıyla yayımlandı.')),
      );

      await _loadData();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _confirmDeleteEvent(Event event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Etkinliği Sil'),
        content: Text(
          '"${event.title}" etkinliğini silmek istediğinize emin misiniz? '
          'Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteEvent(event);
    }
  }

  Future<void> _deleteEvent(Event event) async {
    if (widget.authToken == null) return;

    try {
      await EventService.deleteEvent(
        eventId: event.id,
        token: widget.authToken!,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Etkinlik silindi.')));

      await _loadData();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Widget _buildEventCard(Event event) {
    final statusColor = event.status == 'PUBLISHED'
        ? _successColor
        : event.status == 'DRAFT'
        ? _warningColor
        : _textColor.withValues(alpha: 0.6);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE4E0ED)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  event.title,
                  style: const TextStyle(
                    color: _textColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _eventStatusLabel(event.status),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                size: 16,
                color: _primaryColor,
              ),
              const SizedBox(width: 6),
              Text(
                '${event.startDateTime.day.toString().padLeft(2, '0')}.'
                '${event.startDateTime.month.toString().padLeft(2, '0')}.'
                '${event.startDateTime.year}',
                style: const TextStyle(color: _textColor, fontSize: 12),
              ),
              const SizedBox(width: 14),
              const Icon(Icons.people_outline, size: 16, color: _primaryColor),
              const SizedBox(width: 5),
              Text(
                '${event.registeredCount}'
                '${event.capacity != null ? ' / ${event.capacity}' : ''} kayıt',
                style: const TextStyle(color: _textColor, fontSize: 12),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (event.status == 'DRAFT')
                OutlinedButton.icon(
                  onPressed: () => _openEditEventForm(event),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Düzenle'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _primaryColor,
                  ),
                ),
              if (event.status == 'DRAFT')
                OutlinedButton.icon(
                  onPressed: () => _publishEvent(event),
                  icon: const Icon(Icons.publish_rounded, size: 18),
                  label: const Text('Yayımla'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _successColor,
                  ),
                ),
              if (event.status == 'DRAFT')
                OutlinedButton.icon(
                  onPressed: () => _confirmDeleteEvent(event),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Sil'),
                  style: OutlinedButton.styleFrom(foregroundColor: _errorColor),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openEventForm(List<Club> approvedClubs) async {
    if (widget.authToken == null) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            EventFormScreen(authToken: widget.authToken!, clubs: approvedClubs),
      ),
    );

    if (result == true && mounted) {
      await _loadData();
    }
  }

  Future<void> _openEditEventForm(Event event) async {
    if (widget.authToken == null) return;

    final approvedClubs = _clubs.where((club) => club.isApproved).toList();

    if (!approvedClubs.any((club) => club.id == event.clubId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu etkinliğin kulübü artık onaylı değil.'),
        ),
      );
      return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EventFormScreen(
          authToken: widget.authToken!,
          clubs: approvedClubs,
          event: event,
        ),
      ),
    );

    if (result == true && mounted) {
      await _loadData();
    }
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: _errorColor,
              ),
              const SizedBox(height: 12),
              const Text(
                'Bilgiler yüklenemedi.',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadData,
                child: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      );
    }

    final approvedClubs = _clubs.where((club) => club.isApproved).toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      color: _primaryColor,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            'Merhaba, ${widget.userDisplayName ?? 'Kulüp Temsilcisi'}!',
            style: const TextStyle(
              color: _textColor,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Kulüp yönetim paneline hoş geldiniz.',
            style: TextStyle(
              color: _textColor.withValues(alpha: 0.65),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 22),
          _buildSectionTitle(
            'Kulüplerim',
            'Kulüp başvurularınızı ve onay durumlarını takip edin.',
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => _openEventForm(approvedClubs),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Yeni Etkinlik Oluştur'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          if (_clubs.isEmpty)
            _emptyCard(
              'Henüz kulüp başvurunuz bulunmuyor.',
              Icons.groups_outlined,
            )
          else
            ..._clubs.map(_buildClubCard),
          const SizedBox(height: 22),
          _buildSectionTitle(
            'Etkinliklerim',
            'Kulüplerinize ait etkinlikleri görüntüleyin.',
          ),
          const SizedBox(height: 12),
          if (approvedClubs.isEmpty)
            _emptyCard(
              'Etkinlik yönetimi için en az bir kulübünüzün '
              'onaylanması gerekiyor.',
              Icons.event_busy_outlined,
            )
          else if (_events.isEmpty)
            _emptyCard(
              'Henüz oluşturulmuş bir etkinliğiniz yok.',
              Icons.event_note_outlined,
            )
          else
            ..._events.map(_buildEventCard),
          const SizedBox(height: 20),
          Center(
            child: TextButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Bilgileri Yenile'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE4E0ED)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: _primaryColor.withValues(alpha: 0.7)),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _textColor.withValues(alpha: 0.75),
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        foregroundColor: _textColor,
        title: const Text(
          'KampüsLink',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _loadData,
            tooltip: 'Yenile',
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            onPressed: widget.onLogout,
            tooltip: 'Çıkış Yap',
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: _buildContent(),
    );
  }
}
