import 'package:flutter/material.dart';

import '../models/club.dart';
import '../services/event_service.dart';
import '../models/event.dart';

class EventFormScreen extends StatefulWidget {
  final String authToken;
  final List<Club> clubs;
  final Event? event;

  const EventFormScreen({
    super.key,
    required this.authToken,
    required this.clubs,
    this.event,
  });

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  static const Color primaryColor = Color(0xFF545D96);

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _capacityController = TextEditingController();
  final _imageController = TextEditingController();

  final List<Map<String, String>> _categories = [
    {'value': 'TECHNOLOGY', 'label': 'Teknoloji'},
    {'value': 'CAREER', 'label': 'Kariyer'},
    {'value': 'EDUCATION', 'label': 'Eğitim'},
    {'value': 'ENTREPRENEURSHIP', 'label': 'Girişimcilik'},
    {'value': 'CULTURE_ART', 'label': 'Kültür ve Sanat'},
    {'value': 'SPORTS', 'label': 'Spor'},
    {'value': 'SOCIAL', 'label': 'Sosyal'},
    {'value': 'OTHER', 'label': 'Diğer'},
  ];

  int? _selectedClubId;
  String _selectedCategory = 'OTHER';

  DateTime? _startDateTime;
  DateTime? _endDateTime;
  DateTime? _registrationDeadline;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final event = widget.event;

    if (event != null) {
      _titleController.text = event.title;
      _descriptionController.text = event.description;
      _locationController.text = event.location;
      _capacityController.text = event.capacity?.toString() ?? '';
      _imageController.text = event.coverImageUrl;

      _selectedClubId = event.clubId;
      _selectedCategory = event.category;

      _startDateTime = event.startDateTime.toLocal();
      _endDateTime = event.endDateTime.toLocal();
      _registrationDeadline = event.registrationDeadline?.toLocal();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _capacityController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime? current) async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );

    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: current != null
          ? TimeOfDay.fromDateTime(current)
          : TimeOfDay.now(),
    );

    if (time == null) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) return 'Tarih ve saat seçin';

    final date =
        '${value.day.toString().padLeft(2, '0')}.'
        '${value.month.toString().padLeft(2, '0')}.'
        '${value.year}';

    final time =
        '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';

    return '$date - $time';
  }

  Widget _textField({
    required String label,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE4E0ED)),
          ),
        ),
        validator: (value) {
          if (requiredField && (value == null || value.trim().isEmpty)) {
            return '$label alanı zorunludur.';
          }
          return null;
        },
      ),
    );
  }

  Widget _dateTimeField({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    _formatDateTime(value),
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
              if (onClear != null && value != null)
                IconButton(onPressed: onClear, icon: const Icon(Icons.close)),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _saveEvent() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedClubId == null) {
      _showMessage('Lütfen bir kulüp seçin.');
      return;
    }

    if (_startDateTime == null || _endDateTime == null) {
      _showMessage('Başlangıç ve bitiş tarihlerini seçin.');
      return;
    }

    if (!_endDateTime!.isAfter(_startDateTime!)) {
      _showMessage('Bitiş tarihi başlangıçtan sonra olmalıdır.');
      return;
    }

    if (_registrationDeadline != null &&
        !_registrationDeadline!.isBefore(_startDateTime!)) {
      _showMessage('Kayıt son tarihi etkinlik başlangıcından önce olmalıdır.');
      return;
    }

    final capacityText = _capacityController.text.trim();
    final capacity = capacityText.isEmpty ? null : int.tryParse(capacityText);

    if (capacityText.isNotEmpty && (capacity == null || capacity <= 0)) {
      _showMessage('Kontenjan pozitif bir sayı olmalıdır.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final eventData = {
        'club': _selectedClubId,
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'category': _selectedCategory,
        'location': _locationController.text.trim(),
        'start_datetime': _startDateTime!.toUtc().toIso8601String(),
        'end_datetime': _endDateTime!.toUtc().toIso8601String(),
        'registration_deadline': _registrationDeadline
            ?.toUtc()
            .toIso8601String(),
        'capacity': capacity,
        'cover_image_url': _imageController.text.trim(),
      };

      if (widget.event == null) {
        await EventService.createEvent(
          token: widget.authToken,
          data: eventData,
        );
      } else {
        await EventService.updateEvent(
          eventId: widget.event!.id,
          token: widget.authToken,
          data: eventData,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Etkinlik taslak olarak oluşturuldu.')),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FC),
      appBar: AppBar(
        title: Text(
          widget.event == null ? 'Yeni Etkinlik' : 'Etkinliği Düzenle',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: const Color(0xFFF5F3FC),
        foregroundColor: const Color(0xFF20212A),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'Etkinlik Bilgileri',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<int>(
              value: _selectedClubId,
              decoration: const InputDecoration(
                labelText: 'Kulüp',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
              ),
              items: widget.clubs.map((club) {
                return DropdownMenuItem(value: club.id, child: Text(club.name));
              }).toList(),
              onChanged: (value) {
                setState(() => _selectedClubId = value);
              },
              validator: (value) =>
                  value == null ? 'Bir kulüp seçmelisiniz.' : null,
            ),
            const SizedBox(height: 15),

            _textField(label: 'Etkinlik Başlığı', controller: _titleController),
            _textField(
              label: 'Açıklama',
              controller: _descriptionController,
              maxLines: 4,
            ),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
              ),
              items: _categories.map((category) {
                return DropdownMenuItem(
                  value: category['value'],
                  child: Text(category['label']!),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategory = value);
                }
              },
            ),
            const SizedBox(height: 15),

            _textField(
              label: 'Etkinlik Konumu',
              controller: _locationController,
            ),
            _dateTimeField(
              label: 'Başlangıç Tarihi ve Saati',
              value: _startDateTime,
              onTap: () async {
                final value = await _pickDateTime(_startDateTime);
                if (value != null) {
                  setState(() => _startDateTime = value);
                }
              },
            ),
            _dateTimeField(
              label: 'Bitiş Tarihi ve Saati',
              value: _endDateTime,
              onTap: () async {
                final value = await _pickDateTime(_endDateTime);
                if (value != null) {
                  setState(() => _endDateTime = value);
                }
              },
            ),
            _dateTimeField(
              label: 'Kayıt Son Tarihi (İsteğe Bağlı)',
              value: _registrationDeadline,
              onTap: () async {
                final value = await _pickDateTime(_registrationDeadline);
                if (value != null) {
                  setState(() => _registrationDeadline = value);
                }
              },
              onClear: () {
                setState(() => _registrationDeadline = null);
              },
            ),
            _textField(
              label: 'Kontenjan (Boş bırakılırsa sınırsız)',
              controller: _capacityController,
              keyboardType: TextInputType.number,
              requiredField: false,
            ),
            _textField(
              label: 'Kapak Görseli URL (İsteğe Bağlı)',
              controller: _imageController,
              keyboardType: TextInputType.url,
              requiredField: false,
            ),

            const SizedBox(height: 10),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveEvent,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  widget.event == null
                      ? 'Etkinlik oluştur.'
                      : 'Etkinlik güncelle.',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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
