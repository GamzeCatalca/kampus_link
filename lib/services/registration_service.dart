
import '../config/api_config.dart';
import 'api_service.dart';

class RegistrationService {
  // Öğrenciyi etkinliğe kaydeder.
  static Future<Map<String, dynamic>> registerEvent({
    required int eventId,
    required String token,
  }) async {
    final response = await ApiService.post(
      ApiConfig.registrationsEndpoint,
      body: {'event': eventId},
      token: token,
    );

    return Map<String, dynamic>.from(response as Map);
  }

  // Öğrencinin tüm etkinlik kayıtlarını getirir.
  static Future<List<Map<String, dynamic>>> fetchMyRegistrations({
    required String token,
  }) async {
    final response = await ApiService.get(
      '${ApiConfig.registrationsEndpoint}my/',
      token: token,
    );

    dynamic results = response;

    if (response is Map) {
      results = response['results'] ?? response['data'] ?? [];
    }

    if (results is! List) {
      return [];
    }

    return results
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // Kayıt ID'si üzerinden etkinlik kaydını iptal eder.
  static Future<Map<String, dynamic>> cancelRegistration({
    required int registrationId,
    required String token,
  }) async {
    final response = await ApiService.post(
      '${ApiConfig.registrationsEndpoint}$registrationId/cancel/',
      token: token,
    );

    return Map<String, dynamic>.from(response as Map);
  }
}
