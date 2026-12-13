import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/auth_user.dart';
import 'api_service.dart';

class AuthService {
  static const String _accessTokenKey = 'kampuslink_access_token';
  static const String _refreshTokenKey = 'kampuslink_refresh_token';
  static const String _userJsonKey = 'kampuslink_user_json';
  static const String _rememberMeKey = 'kampuslink_remember_me';

  static String? _accessToken;
  static String? _refreshToken;
  static AuthUser? _currentUser;

  static String? get accessToken => _accessToken;
  static String? get refreshToken => _refreshToken;
  static AuthUser? get currentUser => _currentUser;
  static bool get isLoggedIn =>
      _accessToken != null && _accessToken!.isNotEmpty;

  static Future<void> _persistSession({
    required bool rememberMe,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, rememberMe);

    if (rememberMe &&
        _accessToken != null &&
        _accessToken!.isNotEmpty &&
        _currentUser != null) {
      await prefs.setString(_accessTokenKey, _accessToken!);
      if (_refreshToken != null && _refreshToken!.isNotEmpty) {
        await prefs.setString(_refreshTokenKey, _refreshToken!);
      } else {
        await prefs.remove(_refreshTokenKey);
      }
      await prefs.setString(_userJsonKey, jsonEncode(_currentUser!.toJson()));
    } else {
      await _clearStorageOnly(prefs);
    }
  }

  static Future<void> _clearStorageOnly(SharedPreferences prefs) async {
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userJsonKey);
  }

  /// Uygulama açılışında kayıtlı oturumu ve profil bilgilerini geri yükler.
  static Future<AuthUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool(_rememberMeKey) ?? false;
    if (!rememberMe) {
      return null;
    }

    final savedAccess = prefs.getString(_accessTokenKey);
    final savedRefresh = prefs.getString(_refreshTokenKey);
    final savedUserJson = prefs.getString(_userJsonKey);

    if (savedAccess == null || savedAccess.isEmpty) {
      return null;
    }

    _accessToken = savedAccess;
    _refreshToken = savedRefresh;

    if (savedUserJson != null && savedUserJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedUserJson) as Map<String, dynamic>;
        _currentUser = AuthUser.fromJson(decoded);
      } catch (_) {}
    }

    try {
      final profile = await fetchProfile();
      await prefs.setString(_userJsonKey, jsonEncode(profile.toJson()));
      return profile;
    } catch (_) {
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        try {
          final profile = await fetchProfile();
          await prefs.setString(_userJsonKey, jsonEncode(profile.toJson()));
          return profile;
        } catch (_) {}
      }
      return _currentUser;
    }
  }

  /// Kullanıcı girişi yapar ve token/kullanıcı bilgilerini saklar.
  static Future<AuthUser> login({
    required String email,
    required String password,
    bool rememberMe = true,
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
      } else if (_accessToken != null && _accessToken!.isNotEmpty) {
        await fetchProfile();
      }
    }

    if (_currentUser == null) {
      throw Exception('Kullanıcı bilgileri alınamadı.');
    }

    await _persistSession(rememberMe: rememberMe);
    return _currentUser!;
  }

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
      final rawUser = response['user'] is Map<String, dynamic>
          ? response['user'] as Map<String, dynamic>
          : response;
      _currentUser = AuthUser.fromJson(rawUser);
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
        if (response['refresh'] != null &&
            response['refresh'].toString().isNotEmpty) {
          _refreshToken = response['refresh'].toString();
        }

        final prefs = await SharedPreferences.getInstance();
        if (prefs.getBool(_rememberMeKey) ?? false) {
          await prefs.setString(_accessTokenKey, _accessToken!);
          if (_refreshToken != null && _refreshToken!.isNotEmpty) {
            await prefs.setString(_refreshTokenKey, _refreshToken!);
          }
        }
        return true;
      }
      return false;
    } catch (_) {
      await logout();
      return false;
    }
  }

  /// Şifre sıfırlama e-postası talep eder.
  static Future<void> requestPasswordReset(String email) async {
    await ApiService.post(
      ApiConfig.passwordResetEndpoint,
      body: {'email': email.trim()},
    );
  }

  /// Doğrulama e-postasını yeniden gönderir.
  static Future<void> resendVerificationEmail(String email) async {
    await ApiService.post(
      ApiConfig.resendVerificationEndpoint,
      body: {'email': email.trim()},
    );
  }

  /// Oturumu kapatır ve saklanan verileri temizler.
  static Future<void> logout() async {
    _accessToken = null;
    _refreshToken = null;
    _currentUser = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_rememberMeKey);
    await _clearStorageOnly(prefs);
  }
}