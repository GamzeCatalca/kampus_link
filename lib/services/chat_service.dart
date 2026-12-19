
import '../config/api_config.dart';
import 'api_service.dart';

class ChatService {
  // Öğrenci arama
  static Future<List<Map<String, dynamic>>> searchStudents({
    required String query,
    required String token,
  }) async {
    final encodedQuery = Uri.encodeQueryComponent(query);

    final response = await ApiService.get(
      '${ApiConfig.chatStudentsEndpoint}?q=$encodedQuery',
      token: token,
    );

    return _parseList(response);
  }

  // Konuşmaları listeleme
  static Future<List<Map<String, dynamic>>> fetchConversations({
    required String token,
  }) async {
    final response = await ApiService.get(
      ApiConfig.chatConversationsEndpoint,
      token: token,
    );

    return _parseList(response);
  }

  // Yeni konuşma başlatma
  static Future<Map<String, dynamic>> createConversation({
    required int studentId,
    required String token,
  }) async {
    final response = await ApiService.post(
      ApiConfig.chatConversationsEndpoint,
      body: {
        'student_id': studentId,
      },
      token: token,
    );

    return _parseObject(response);
  }

  // Konuşmadaki mesajları listeleme
  static Future<List<Map<String, dynamic>>> fetchMessages({
    required int conversationId,
    required String token,
  }) async {
    final response = await ApiService.get(
      ApiConfig.chatMessagesEndpoint(conversationId),
      token: token,
    );

    return _parseList(response);
  }

  // Mesaj gönderme
  static Future<Map<String, dynamic>> sendMessage({
    required int conversationId,
    required String content,
    required String token,
  }) async {
    final response = await ApiService.post(
      ApiConfig.chatMessagesEndpoint(conversationId),
      body: {
        'content': content,
      },
      token: token,
    );

    return _parseObject(response);
  }

  static List<Map<String, dynamic>> _parseList(dynamic response) {
    if (response is List) {
      return response
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    }

    if (response is Map && response['results'] is List) {
      return (response['results'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    }

    throw Exception('Beklenmeyen liste yanıtı alındı.');
  }

  static Map<String, dynamic> _parseObject(dynamic response) {
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }

    throw Exception('Beklenmeyen nesne yanıtı alındı.');
  }
}
