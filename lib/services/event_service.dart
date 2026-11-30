import '../config/api_config.dart';
import '../models/event.dart';
import 'api_service.dart';

class EventService {
  static Future<List<Event>> fetchEvents({
    String? token,
    String? searchQuery,
    String? category,
    String? university,
  }) async {
    final queryParams = <String, String>{};

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      queryParams['search'] = searchQuery.trim();
    }
    if (category != null &&
        category.trim().isNotEmpty &&
        category.trim() != 'All') {
      queryParams['category'] = category.trim();
    }
    if (university != null && university.trim().isNotEmpty) {
      queryParams['university'] = university.trim();
    }

    final basePath = ApiConfig.eventsEndpoint;
    final endpoint = queryParams.isEmpty
        ? basePath
        : '$basePath?${Uri(queryParameters: queryParams).query}';

    final response = await ApiService.get(endpoint, token: token);

    final List<dynamic> rawItems;
    if (response is List<dynamic>) {
      rawItems = response;
    } else if (response is Map<String, dynamic> &&
        response['results'] is List<dynamic>) {
      rawItems = response['results'] as List<dynamic>;
    } else {
      throw Exception('Unexpected events response format.');
    }

    final List<Event> parsedEvents = [];
    for (final item in rawItems) {
      if (item is Map<String, dynamic>) {
        parsedEvents.add(_mapEventJson(item));
      }
    }
    return parsedEvents;
  }

  static Event _mapEventJson(Map<String, dynamic> source) {
    final normalized = Map<String, dynamic>.from(source);

    if (normalized['club'] is Map<String, dynamic>) {
      final clubMap = normalized['club'] as Map<String, dynamic>;
      normalized['club'] = clubMap['id'];
      normalized['club_name'] ??= clubMap['name'] ?? '';
    }

    normalized['title'] = (normalized['title'] ?? '').toString();
    normalized['description'] = (normalized['description'] ?? '').toString();
    normalized['location'] = (normalized['location'] ?? '').toString();
    normalized['cover_image_url'] =
        (normalized['cover_image_url'] ?? '').toString();
    normalized['status'] = (normalized['status'] ?? '').toString();
    normalized['club_name'] = (normalized['club_name'] ?? '').toString();
    normalized['university_name'] =
        (normalized['university_name'] ?? '').toString();
    normalized['registered_count'] =
        (normalized['registered_count'] as int?) ?? 0;

    return Event.fromJson(normalized);
  }
}