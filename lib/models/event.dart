class Event {
  final int id;
  final String title;
  final String description;
  final String category;
  final String location;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final DateTime? registrationDeadline;
  final int? capacity;
  final int registeredCount;
  final int? remainingCapacity;
  final String? myRegistrationStatus;
  final String coverImageUrl;
  final String status;
  final int clubId;
  final String clubName;
  final String universityName;

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.location,
    required this.startDateTime,
    required this.endDateTime,
    this.registrationDeadline,
    this.capacity,
    required this.registeredCount,
    this.remainingCapacity,
    this.myRegistrationStatus,
    required this.coverImageUrl,
    required this.status,
    required this.clubId,
    required this.clubName,
    required this.universityName,
  });

  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: (json['id'] as num).toInt(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? 'OTHER').toString(),
      location: (json['location'] ?? '').toString(),
      startDateTime: DateTime.parse(json['start_datetime'].toString()),
      endDateTime: DateTime.parse(json['end_datetime'].toString()),
      registrationDeadline: json['registration_deadline'] != null
          ? DateTime.parse(json['registration_deadline'].toString())
          : null,
      capacity: json['capacity'] == null
          ? null
          : (json['capacity'] as num).toInt(),
      registeredCount: (json['registered_count'] as num?)?.toInt() ?? 0,
      remainingCapacity: json['remaining_capacity'] == null
          ? null
          : (json['remaining_capacity'] as num).toInt(),
      myRegistrationStatus: json['my_registration_status']?.toString(),
      coverImageUrl: (json['cover_image_url'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      clubId: (json['club'] as num).toInt(),
      clubName: (json['club_name'] ?? '').toString(),
      universityName: (json['university_name'] ?? '').toString(),
    );
  }
}
