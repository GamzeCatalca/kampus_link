import '../config/api_config.dart';
import '../models/auth_user.dart';
import 'api_service.dart';

class AuthService {
  static String? _accessToken;
  static String? _refreshToken;
  static AuthUser? _currentUser;

  static String? get accessToken => _accessToken;
  static String? get refreshToken => _refreshToken;
  static AuthUser? get currentUser => _currentUser;
  static bool get isLoggedIn =>
      _accessToken != null && _accessToken!.isNotEmpty;

  /// Kullanıcı girişi yapar ve token/kullanıcı bilgilerini saklar.
  static Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final response = await ApiService.post(
      ApiConfig.loginEndpoint,
      body: {'email': email.trim(), 'password': password},
    );

    if (response is Map<String, dynamic>) {
      _accessToken = (response['access'] ?? response['token'])?.toString();
      _refreshToken = response['refresh']?.toString();

      if (response['user'] is Map<String, dynamic>) {
        _currentUser = AuthUser.fromJson(
          response['user'] as Map<String, dynamic>,
        );
      } else if (_accessToken != null) {
        await fetchProfile();
      }
    }

    if (_currentUser == null) {
      throw Exception('Kullanıcı bilgileri alınamadı.');
    }

    return _currentUser!;
  }

  /// Yeni kullanıcı kaydı oluşturur.
  /// Yeni kullanıcı kaydı oluşturur.
/// Yeni kullanıcı kaydı oluşturur.
  static Future<void> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String role = 'STUDENT',
    int? universityId,
    String? clubName,
    String? clubCategory,
    String? representativeRole,
    String? verificationNote,
    String? verificationDocumentRef,
    bool acceptedTerms = true,
    bool readKvkkNotice = true,
    bool marketingConsent = false,
  }) async {
    final trimmedClubName = clubName?.trim();
    final trimmedClubCategory = clubCategory?.trim();
    final trimmedRepRole = representativeRole?.trim();
    final trimmedVerificationNote = verificationNote?.trim();
    final trimmedDocumentRef = verificationDocumentRef?.trim();

    final body = <String, dynamic>{
      'email': email.trim(),
      'password': password,
      'first_name': firstName.trim(),
      'last_name': lastName.trim(),
      'role': role,
      'accepted_terms': acceptedTerms,
      'read_kvkk_notice': readKvkkNotice,
      'marketing_consent': marketingConsent,
      if (universityId != null) 'university': universityId,
      if (role == 'CLUB_REP') ...{
        if (trimmedClubName != null && trimmedClubName.isNotEmpty)
          'club_name': trimmedClubName,
        if (trimmedClubCategory != null && trimmedClubCategory.isNotEmpty)
          'club_category': trimmedClubCategory,
        if (trimmedRepRole != null && trimmedRepRole.isNotEmpty)
          'representative_role': trimmedRepRole,
        if (trimmedVerificationNote != null &&
            trimmedVerificationNote.isNotEmpty)
          'verification_note': trimmedVerificationNote,
        if (trimmedDocumentRef != null && trimmedDocumentRef.isNotEmpty)
          'verification_document_ref': trimmedDocumentRef,
        'verification_status': 'PENDING_MANUAL_REVIEW',
      },
    };

    await ApiService.post(
      ApiConfig.registerEndpoint,
      body: body,
    );
  }

  /// Mevcut access token ile kullanıcı profilini backend'den çeker.
  static Future<AuthUser> fetchProfile() async {
    if (_accessToken == null || _accessToken!.isEmpty) {
      throw Exception('Oturum açılmamış.');
    }

    final response = await ApiService.get(
      ApiConfig.profileEndpoint,
      token: _accessToken,
    );

    if (response is Map<String, dynamic>) {
      _currentUser = AuthUser.fromJson(response);
      return _currentUser!;
    }

    throw Exception('Profil verisi geçersiz.');
  }

  /// Access token süresi dolduğunda refresh token ile yeniler.
  static Future<bool> refreshAccessToken() async {
    if (_refreshToken == null || _refreshToken!.isEmpty) {
      return false;
    }

    try {
      final response = await ApiService.post(
        ApiConfig.tokenRefreshEndpoint,
        body: {'refresh': _refreshToken},
      );

      if (response is Map<String, dynamic> && response['access'] != null) {
        _accessToken = response['access'].toString();
        return true;
      }
      return false;
    } catch (_) {
      logout();
      return false;
    }
  }

  /// Oturumu kapatır ve saklanan verileri temizler.
  static void logout() {
    _accessToken = null;
    _refreshToken = null;
    _currentUser = null;
  }
}
