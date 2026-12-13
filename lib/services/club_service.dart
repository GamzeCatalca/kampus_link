import '../config/api_config.dart';
import '../models/club.dart';
import 'api_service.dart';

class ClubService {
  static Future<List<Club>> fetchClubs({String? token}) async {
    final response = await ApiService.get(
      ApiConfig.clubsEndpoint,
      token: token,
    );

    dynamic results = response;

    if (response is Map) {
      results = response['results'] ?? response['data'] ?? [];
    }

    if (results is! List) {
      throw Exception('Kulüp listesi beklenen formatta alınamadı.');
    }

    return results
        .whereType<Map>()
        .map((json) => Club.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  static Future<List<Club>> fetchMyClubs({required String? token}) async {
    if (token == null || token.isEmpty) {
      throw Exception('Oturum bilgisi bulunamadı. Lütfen tekrar giriş yapın.');
    }

    final response = await ApiService.get(
      '${ApiConfig.clubsEndpoint}my/',
      token: token,
    );

    dynamic results = response;

    // Hem doğrudan liste hem de sayfalı API yanıtını destekle.
    if (response is Map<String, dynamic>) {
      results = response['results'] ?? response['data'];
    }

    if (results is! List) {
      throw Exception('Kulüp bilgileri beklenen formatta alınamadı.');
    }

    return results
        .whereType<Map<String, dynamic>>()
        .map((json) => Club.fromJson(json))
        .toList();
  }

  static Future<List<Club>> fetchPendingClubs({required String? token}) async {
    if (token == null || token.isEmpty) {
      throw Exception('Oturum bilgisi bulunamadı.');
    }

    final response = await ApiService.get(
      '${ApiConfig.clubsEndpoint}pending/',
      token: token,
    );

    dynamic results = response;

    if (response is Map<String, dynamic>) {
      results = response['results'] ?? response['data'];
    }

    if (results is! List) {
      throw Exception('Başvuru listesi beklenen formatta alınamadı.');
    }

    return results
        .whereType<Map<String, dynamic>>()
        .map((json) => Club.fromJson(json))
        .toList();
  }

  static Future<void> reviewClub({
    required int clubId,
    required String status,
    required String? token,
  }) async {
    if (token == null || token.isEmpty) {
      throw Exception('Oturum bilgisi bulunamadı.');
    }

    if (status != 'APPROVED' && status != 'REJECTED') {
      throw Exception('Geçersiz başvuru durumu.');
    }

    await ApiService.patch(
      '${ApiConfig.clubsEndpoint}$clubId/review/',
      body: {'status': status},
      token: token,
    );
  }
}
