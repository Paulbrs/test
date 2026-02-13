import 'dart:convert';
import 'package:http/http.dart' as http;

/// Базовый URL API авторизации.
const String _baseUrl =
    'https://d5dsstfjsletfcftjn3b.apigw.yandexcloud.net';

/// Ответ confirm_code и refresh_token: JWT + RT.
class TokenPair {
  final String jwt;
  final String refreshToken;

  TokenPair({required this.jwt, required this.refreshToken});

  factory TokenPair.fromJson(Map<String, dynamic> json) {
    return TokenPair(
      jwt: json['access_token'] as String? ??
          json['jwt'] as String? ??
          json['token'] as String? ??
          '',
      refreshToken: json['refresh_token'] as String? ??
          json['rt'] as String? ??
          json['token'] as String? ??
          '',
    );
  }
}

/// Ответ GET /auth — данные пользователя.
class AuthUser {
  final String userId;

  AuthUser({required this.userId});

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final id = json['user_id'] ?? json['id'] ?? json['userId'];
    return AuthUser(userId: id?.toString() ?? '');
  }
}

/// Клиент API авторизации.
class AuthApi {
  /// Отправка одноразового кода на почту.
  static Future<void> sendLoginCode(String email) async {
    final uri = Uri.parse('$_baseUrl/login');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AuthApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
  }

  /// Ввод кода и получение JWT + RT.
  /// POST /confirm_code {"email": "...", "code": 12345}
  static Future<TokenPair> confirmCode(String email, int code) async {
    final uri = Uri.parse('$_baseUrl/confirm_code');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'code': code}),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AuthApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return TokenPair.fromJson(data);
  }

  /// Получение новой пары JWT + RT по RT.
  /// POST /refresh_token {"token": "{{RT}}"}
  static Future<TokenPair> refreshToken(String refreshToken) async {
    final uri = Uri.parse('$_baseUrl/refresh_token');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'token': refreshToken}),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AuthApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return TokenPair.fromJson(data);
  }

  /// Получение user_id. Header: Auth: "Bearer jwt"
  /// GET /auth
  static Future<AuthUser> getAuthUser(String jwt) async {
    final uri = Uri.parse('$_baseUrl/auth');
    final response = await http.get(
      uri,
      headers: {'Auth': 'Bearer $jwt'},
    );
    if (response.statusCode != 200) {
      throw AuthApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return AuthUser.fromJson(data);
  }
}

class AuthApiException implements Exception {
  final int statusCode;
  final String body;

  AuthApiException({required this.statusCode, required this.body});

  @override
  String toString() => 'AuthApiException($statusCode): $body';
}
