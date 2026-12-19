
class ApiConfig {
  static const String baseUrl = 'http://127.0.0.1:8000/api';

  // Auth Endpoints
  static const String loginEndpoint = '/auth/login/';
  static const String registerEndpoint = '/auth/register/';
  static const String tokenRefreshEndpoint = '/auth/token/refresh/';
  static const String profileEndpoint = '/auth/profile/';
  static const String passwordResetEndpoint = '/auth/password-reset/';
  static const String resendVerificationEndpoint =
      '/auth/resend-verification/';

  // Other Endpoints
  static const String eventsEndpoint = '/events/';
  static const String registrationsEndpoint = '/registrations/';
  static const String universitiesEndpoint = '/universities/';
  static const String clubsEndpoint = '/clubs/';

  // Chat Endpoints
  static const String chatStudentsEndpoint = '/chat/students/';
  static const String chatConversationsEndpoint = '/chat/conversations/';

  static String chatMessagesEndpoint(int conversationId) =>
      '/chat/conversations/$conversationId/messages/';
}
