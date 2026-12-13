
class Club {
  final int id;
  final int universityId;
  final String universityName;
  final String name;
  final String slug;
  final String category;
  final String description;
  final String logoUrl;
  final String representativeRole;
  final String status;

  Club({
    required this.id,
    required this.universityId,
    required this.universityName,
    required this.name,
    required this.slug,
    required this.category,
    required this.description,
    required this.logoUrl,
    required this.representativeRole,
    required this.status,
  });

  factory Club.fromJson(Map<String, dynamic> json) {
    return Club(
      id: (json['id'] as num).toInt(),
      universityId: (json['university'] as num).toInt(),
      universityName: (json['university_name'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      logoUrl: (json['logo_url'] ?? '').toString(),
      representativeRole:
          (json['representative_role'] ?? '').toString(),
      status: (json['status'] ?? '').toString().toUpperCase(),
    );
  }

  bool get isApproved => status == 'APPROVED';
  bool get isPending => status == 'PENDING';
  bool get isRejected => status == 'REJECTED';
}
