import '../config/api_config.dart';
import '../models/event.dart';
import 'api_service.dart';

class EventService {
  static Future<List<Event>> fetchEvents({
    String? token,
    String? searchQuery,
    String? category,
    String? university,
    String? club,
    String? ordering,
    bool? availableOnly,
    bool? registeredOnly,
  }) async {
    final queryParams = <String, String>{'page_size': '50'};

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      queryParams['search'] = searchQuery.trim();
    }

    if (category != null &&
        category.trim().isNotEmpty &&
        category.trim() != 'All') {
      queryParams['category'] = category.trim().toUpperCase();
    }

    if (university != null && university.trim().isNotEmpty) {
      queryParams['university'] = university.trim();
    }

    if (club != null && club.trim().isNotEmpty) {
      queryParams['club'] = club.trim();
    }

    if (ordering != null && ordering.trim().isNotEmpty) {
      queryParams['ordering'] = ordering.trim();
    }

    if (availableOnly != null) {
      queryParams['available'] = availableOnly.toString();
    }

    if (registeredOnly != null) {
      queryParams['registered'] = registeredOnly.toString();
    }

    final basePath = ApiConfig.eventsEndpoint;
    final parsedEvents = <Event>[];

    var page = 1;
    const maxPages = 100;

    while (page <= maxPages) {
      final params = {...queryParams, 'page': page.toString()};

      final endpoint = '$basePath?${Uri(queryParameters: params).query}';

      final response = await ApiService.get(endpoint, token: token);

      if (response is List<dynamic>) {
        for (final item in response) {
          if (item is Map<String, dynamic>) {
            parsedEvents.add(_mapEventJson(item));
          }
        }
        break;
      }

      if (response is! Map<String, dynamic> || response['results'] is! List) {
        throw Exception('Unexpected events response format.');
      }

      final items = response['results'] as List<dynamic>;

      for (final item in items) {
        if (item is Map<String, dynamic>) {
          parsedEvents.add(_mapEventJson(item));
        }
      }

      if (response['next'] == null) {
        break;
      }

      page++;
    }

    return parsedEvents;
  }

  // Kulüp temsilcisinin kendi etkinliklerini getirir.
  static Future<List<Event>> fetchMyEvents({
    required String token,
  }) async {
    final response = await ApiService.get(
      '${ApiConfig.eventsEndpoint}my/',
      token: token,
    );

    dynamic results = response;

    if (response is Map<String, dynamic>) {
      results = response['results'] ?? response['data'];
    }

    if (results is! List) {
      throw Exception('Etkinlik listesi beklenen formatta alınamadı.');
    }

    return results
        .whereType<Map<String, dynamic>>()
        .map(_mapEventJson)
        .toList();
  }

  // Yeni etkinlik oluşturur. Backend'de başlangıçta DRAFT olur.
  static Future<Event> createEvent({
    required String token,
    required Map<String, dynamic> data,
  }) async {
    final response = await ApiService.post(
      '${ApiConfig.eventsEndpoint}create/',
      token: token,
      body: data,
    );

    if (response is! Map<String, dynamic>) {
      throw Exception('Oluşturulan etkinlik bilgileri alınamadı.');
    }

    return _mapEventJson(response);
  }

  // Taslak etkinliği yayınlar.
  static Future<void> publishEvent({
    required int eventId,
    required String token,
  }) async {
    await ApiService.post(
      '${ApiConfig.eventsEndpoint}$eventId/publish/',
      token: token,
    );
  }

  // Etkinlik bilgilerini günceller.
  static Future<Event> updateEvent({
    required int eventId,
    required String token,
    required Map<String, dynamic> data,
  }) async {
    final response = await ApiService.patch(
      '${ApiConfig.eventsEndpoint}$eventId/update/',
      token: token,
      body: data,
    );

    if (response is! Map<String, dynamic>) {
      throw Exception('Güncellenen etkinlik bilgileri alınamadı.');
    }

    return _mapEventJson(response);
  }

  // Etkinliği siler.
  static Future<void> deleteEvent({
    required int eventId,
    required String token,
  }) async {
    await ApiService.delete(
      '${ApiConfig.eventsEndpoint}$eventId/delete/',
      token: token,
    );
  }


  static Event _mapEventJson(Map<String, dynamic> source) {
    final normalized = Map<String, dynamic>.from(source);

    if (normalized['club'] is Map<String, dynamic>) {
      final clubMap = normalized['club'] as Map<String, dynamic>;
      normalized['club'] = clubMap['id'];
      normalized['club_name'] ??= clubMap['name'] ?? '';
    }

    normalized['registered_count'] = normalized['registered_count'] ?? 0;

    return Event.fromJson(normalized);
  }
}
