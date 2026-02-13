import 'auth_api.dart';
import 'auth_storage.dart';

class AuthCheckResult {
  final bool isAuthorized;
  final String? userId;

  AuthCheckResult({required this.isAuthorized, this.userId});
}

Future<AuthCheckResult> checkAuth() async {
  String? jwt = await AuthStorage.getJwt();
  String? rt = await AuthStorage.getRefreshToken();

  if (jwt == null || jwt.isEmpty) {
    return AuthCheckResult(isAuthorized: false);
  }

  try {
    final user = await AuthApi.getAuthUser(jwt);
    if (user.userId.isNotEmpty) {
      await AuthStorage.saveUserId(user.userId);
      return AuthCheckResult(isAuthorized: true, userId: user.userId);
    }
  } catch (e) {
    if (e is AuthApiException && e.statusCode == 401 && rt != null && rt.isNotEmpty) {
      try {
        final pair = await AuthApi.refreshToken(rt);
        await AuthStorage.saveTokens(pair.jwt, pair.refreshToken);
        final user = await AuthApi.getAuthUser(pair.jwt);
        await AuthStorage.saveUserId(user.userId);
        return AuthCheckResult(isAuthorized: true, userId: user.userId);
      } catch (_) {
        await AuthStorage.clear();
        return AuthCheckResult(isAuthorized: false);
      }
    }
    await AuthStorage.clear();
    return AuthCheckResult(isAuthorized: false);
  }

  var userId = await AuthStorage.getUserId();
  return AuthCheckResult(
    isAuthorized: true,
    userId: userId,
  );
}
