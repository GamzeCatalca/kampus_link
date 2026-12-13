
import 'package:flutter/material.dart';

import '../models/club.dart';
import '../services/club_service.dart';

class AdminHomeScreen extends StatefulWidget {
  final String? authToken;
  final String userDisplayName;
  final VoidCallback onLogout;

  const AdminHomeScreen({
    super.key,
    required this.authToken,
    required this.userDisplayName,
    required this.onLogout,
  });

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  List<Club> _pendingClubs = [];
  bool _isLoading = true;
  String? _errorMessage;
  final Set<int> _reviewingClubIds = {};

  @override
  void initState() {
    super.initState();
    _loadPendingClubs();
  }

  Future<void> _loadPendingClubs() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final clubs = await ClubService.fetchPendingClubs(
        token: widget.authToken,
      );

      if (!mounted) return;

      setState(() {
        _pendingClubs = clubs;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _reviewClub(Club club, String status) async {
    final isApproval = status == 'APPROVED';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isApproval ? 'Başvuruyu onayla' : 'Başvuruyu reddet'),
        content: Text(
          '"${club.name}" kulübünün başvurusunu '
          '${isApproval ? 'onaylamak' : 'reddetmek'} istediğine emin misin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isApproval ? 'Onayla' : 'Reddet'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _reviewingClubIds.add(club.id);
    });

    try {
      await ClubService.reviewClub(
        clubId: club.id,
        status: status,
        token: widget.authToken,
      );

      if (!mounted) return;

      setState(() {
        _pendingClubs.removeWhere((item) => item.id == club.id);
        _reviewingClubIds.remove(club.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isApproval
                ? 'Kulüp başvurusu onaylandı.'
                : 'Kulüp başvurusu reddedildi.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _reviewingClubIds.remove(club.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('İşlem başarısız: $e')),
      );
    }
  }

  Widget _buildClubCard(Club club) {
    final isReviewing = _reviewingClubIds.contains(club.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  child: Icon(Icons.groups_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    club.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(
                  label: const Text('Bekliyor'),
                  avatar: const Icon(Icons.hourglass_empty, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Üniversite: ${club.universityName}'),
            const SizedBox(height: 4),
            Text('Kategori: ${club.category}'),
            if (club.representativeRole.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Temsilci rolü: ${club.representativeRole}'),
            ],
            if (club.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(club.description),
            ],
            const SizedBox(height: 16),
            if (isReviewing)
              const Center(child: CircularProgressIndicator())
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _reviewClub(club, 'REJECTED'),
                      icon: const Icon(Icons.close),
                      label: const Text('Reddet'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _reviewClub(club, 'APPROVED'),
                      icon: const Icon(Icons.check),
                      label: const Text('Onayla'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadPendingClubs,
                child: const Text('Tekrar dene'),
              ),
            ],
          ),
        ),
      );
    }

    if (_pendingClubs.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadPendingClubs,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 140),
            Icon(Icons.check_circle_outline, size: 56),
            SizedBox(height: 16),
            Center(child: Text('Bekleyen kulüp başvurusu bulunmuyor.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPendingClubs,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Bekleyen Başvurular (${_pendingClubs.length})',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          ..._pendingClubs.map(_buildClubCard),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KampusLink Yönetici'),
        actions: [
          IconButton(
            onPressed: _loadPendingClubs,
            tooltip: 'Yenile',
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: widget.onLogout,
            tooltip: 'Çıkış yap',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.admin_panel_settings),
            ),
            title: Text('Hoş geldin, ${widget.userDisplayName}'),
            subtitle: const Text('Yönetici hesabı'),
          ),
          const Divider(height: 1),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }
}
