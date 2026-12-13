import 'package:flutter/material.dart';

import '../models/event.dart';
import '../services/registration_service.dart';

class EventDetailScreen extends StatefulWidget {
  final Event event;
  final String? authToken;

  const EventDetailScreen({
    super.key,
    required this.event,
    required this.authToken,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  static const Color primaryColor = Color(0xFF545D96);
  static const Color backgroundColor = Color(0xFFF5F3FC);

  Map<String, dynamic>? _registration;
  bool _isLoading = true;
  bool _isProcessing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRegistration();
  }

  Future<void> _loadRegistration() async {
    if (widget.authToken == null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final registrations = await RegistrationService.fetchMyRegistrations(
        token: widget.authToken!,
      );

      final matches = registrations.where(
        (item) => int.tryParse(item['event'].toString()) == widget.event.id,
      );

      if (!mounted) return;

      setState(() {
        _registration = matches.isEmpty ? null : matches.first;
        _isLoading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  String get _status =>
      (_registration?['status'] ?? '').toString().toUpperCase();

  bool get _isActive => _status == 'REGISTERED' || _status == 'WAITLISTED';

  Future<void> _register() async {
    if (widget.authToken == null) return;

    setState(() => _isProcessing = true);

    try {
      await RegistrationService.registerEvent(
        eventId: widget.event.id,
        token: widget.authToken!,
      );

      await _loadRegistration();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Etkinlik kaydın oluşturuldu.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Kayıt başarısız: $error')));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _cancel() async {
    final registrationId = int.tryParse(
      (_registration?['id'] ?? '').toString(),
    );

    if (registrationId == null || widget.authToken == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kaydı İptal Et'),
        content: const Text(
          'Bu etkinliğe yaptığın kaydı iptal etmek istiyor musun?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('İptal Et'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isProcessing = true);

    try {
      await RegistrationService.cancelRegistration(
        registrationId: registrationId,
        token: widget.authToken!,
      );

      await _loadRegistration();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Etkinlik kaydın iptal edildi.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('İptal başarısız: $error')));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  String _statusLabel() {
    switch (_status) {
      case 'REGISTERED':
        return 'Kaydın onaylandı';
      case 'WAITLISTED':
        return 'Bekleme listesindesin';
      case 'CANCELLED':
        return 'Kaydın iptal edildi';
      default:
        return 'Henüz kayıt olmadın';
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Etkinlik Detayı'),
        backgroundColor: backgroundColor,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          if (event.coverImageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.network(
                event.coverImageUrl,
                height: 210,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          const SizedBox(height: 20),
          Text(
            event.clubName,
            style: const TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            event.title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          _detailRow(Icons.calendar_today, '${event.startDateTime}'),
          _detailRow(Icons.location_on_outlined, event.location),
          _detailRow(Icons.school_outlined, event.universityName),
          _detailRow(
            Icons.people_outline,
            event.capacity == null
                ? 'Sınırsız kontenjan'
                : '${event.registeredCount} / ${event.capacity} kişi',
          ),
          const SizedBox(height: 22),
          const Text(
            'Etkinlik Hakkında',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            event.description.isEmpty
                ? 'Etkinlik açıklaması bulunmuyor.'
                : event.description,
            style: const TextStyle(fontSize: 15, height: 1.5),
          ),
          const SizedBox(height: 24),
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            Column(
              children: [
                Text('Kayıt durumu alınamadı: $_error'),
                TextButton(
                  onPressed: _loadRegistration,
                  child: const Text('Tekrar Dene'),
                ),
              ],
            )
          else ...[
            if (_registration != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _statusLabel(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            if (_isProcessing)
              const Center(child: CircularProgressIndicator())
            else if (_isActive)
              FilledButton.icon(
                onPressed: _cancel,
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Kaydımı İptal Et'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.all(15),
                ),
              )
            else
              FilledButton.icon(
                onPressed: _register,
                icon: const Icon(Icons.event_available),
                label: Text(
                  _status == 'CANCELLED'
                      ? 'Yeniden Kayıt Ol'
                      : 'Etkinliğe Kayıt Ol',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: primaryColor,
                  padding: const EdgeInsets.all(15),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: primaryColor),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
