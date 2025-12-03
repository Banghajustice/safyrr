// chatbase_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ChatbaseService {
  // Your actual credentials
  static const String _apiKey = '76674cae-fc6e-42d0-b344-9cd0461c7278';
  static const String _chatbotId = '6Zkq6LbidaaH3Jvaf8f2_';
  static const String _baseUrl = 'https://www.chatbase.co/api/v1';

  // CORRECT Function with proper Chatbase API format
  static Future<String> sendMessage(String userMessage) async {
    try {
      final url = Uri.parse('$_baseUrl/chat');
      
      // Headers with API key
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      };

      // CORRECT Request Body for Chatbase API
      final body = jsonEncode({
        'messages': [
          {
            'role': 'user',
            'content': userMessage,
          }
        ],
        'chatbotId': _chatbotId,
        'stream': false,
        'temperature': 0.0,
      });

      print('🚀 Sending request to Chatbase...');
      print('📝 Body: $body');

      final response = await http.post(
        url,
        headers: headers,
        body: body,
      ).timeout(const Duration(seconds: 30));

      print('📡 Response status: ${response.statusCode}');
      print('📡 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        
        // CORRECT Response parsing for Chatbase
        if (jsonResponse.containsKey('text')) {
          return jsonResponse['text'];
        } else if (jsonResponse.containsKey('response')) {
          return jsonResponse['response'];
        } else {
          return 'I received your message but the response format was unexpected.';
        }
      } else {
        print('❌ Chatbase API Error: ${response.statusCode} - ${response.body}');
        return 'Sorry, I\'m having trouble connecting right now. Please try again. Error: ${response.statusCode}';
      }
    } on http.ClientException catch (e) {
      print('❌ Network error: $e');
      return 'Network error: Please check your internet connection.';
    } on TimeoutException catch (e) {
      print('❌ Timeout error: $e');
      return 'Request timeout: Please try again.';
    } catch (e) {
      print('❌ Unexpected error: $e');
      return 'An unexpected error occurred. Please try again.';
    }
  }
}