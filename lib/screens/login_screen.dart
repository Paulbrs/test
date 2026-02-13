import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/auth_api.dart';
import '../services/auth_storage.dart';

/// Валидация email.
bool isValidEmail(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return false;
  final pattern = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  return pattern.hasMatch(trimmed);
}

/// Экран входа: ввод email → отправка кода → ввод кода → получение JWT/RT.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onSuccess,
  });

  final VoidCallback onSuccess;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _emailFocus = FocusNode();
  final _codeFocus = FocusNode();

  bool _isEmailStep = true;
  bool _loading = false;
  bool _emailLocked = false;
  String? _emailError;
  String? _codeError;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _emailFocus.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _clearEmailError() {
    if (_emailError != null) {
      setState(() => _emailError = null);
    }
  }

  void _clearCodeError() {
    if (_codeError != null) {
      setState(() => _codeError = null);
    }
  }

  Future<void> _sendCode() async {
    final email = _emailController.text.trim();
    if (!isValidEmail(email)) {
      setState(() {
        _emailError = 'Please enter valid email!';
        _emailLocked = true;
      });
      return;
    }
    setState(() {
      _emailError = null;
      _loading = true;
    });
    try {
      await AuthApi.sendLoginCode(email);
      if (mounted) {
        setState(() {
          _isEmailStep = false;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _emailError = e is AuthApiException
              ? 'Request failed. Try again.'
              : 'Please enter valid email!';
        });
      }
    }
  }

  Future<void> _confirmCode() async {
    final codeStr = _codeController.text.trim();
    final code = int.tryParse(codeStr);
    if (code == null || codeStr.isEmpty) {
      setState(() => _codeError = 'Please enter valid code!');
      return;
    }
    setState(() {
      _codeError = null;
      _loading = true;
    });
    try {
      final email = _emailController.text.trim();
      final pair = await AuthApi.confirmCode(email, code);
      await _saveTokensAndFetchUser(pair.jwt, pair.refreshToken);
      if (mounted) widget.onSuccess();
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _codeError = e is AuthApiException
              ? 'Invalid code or request failed.'
              : 'Please enter valid code!';
        });
      }
    }
  }

  Future<void> _saveTokensAndFetchUser(String jwt, String rt) async {
    await AuthStorage.saveTokens(jwt, rt);
    try {
      final user = await AuthApi.getAuthUser(jwt);
      await AuthStorage.saveUserId(user.userId);
    } catch (_) {
      // userId сохраним при следующем запросе
    }
    if (mounted) setState(() => _loading = false);
  }

  void _backToEmail() {
    setState(() {
      _isEmailStep = true;
      _codeController.clear();
      _codeError = null;
    });
  }

  void _onChangeEmailPressed() {
    setState(() {
      _emailController.clear();
      _emailError = null;
      _emailLocked = false;
    });
    _emailFocus.requestFocus();
  }

  /// Упрощённый вход через кнопку Google Sign in.
  /// В рамках задания считаем, что при нажатии пользователь авторизован,
  /// а в качестве ID показываем текст "google_sign_in_user".
  Future<void> _signInWithGoogle() async {
    setState(() {
      _loading = true;
    });
    try {
      await AuthStorage.saveUserId('google_sign_in_user');
      if (mounted) {
        widget.onSuccess();
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        toolbarHeight: 80,
        titleSpacing: 24,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Login',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.person_outline,
                  size: 18,
                  color: Colors.black87,
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              'Welcome back',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 49),
            _buildIllustration(),
            const SizedBox(height: 24),
            if (_isEmailStep) _buildEmailStep() else _buildCodeStep(),
            const SizedBox(height: 24),
            _buildMainButton(),
            const SizedBox(height: 24),
            _buildOrDivider(),
            const SizedBox(height: 16),
            _buildGoogleButton(),
            const SizedBox(height: 16),
            _buildSignUpLink(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  /// Картинка на главном экране: путь [test/assets/images/login_illustration.png].
  /// Чтобы показывать картинку — положите файл туда и замените child на:
  /// Image.asset('assets/images/login_illustration.png', fit: BoxFit.contain, height: 180).
  Widget _buildIllustration() {
    return Container(
      height: 180,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Image.asset('assets/images/logo.png', fit: BoxFit.contain, height: 180),
    );
  }

  Widget _buildEmailStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            'Enter Your Email',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: kAccentColor,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _emailController,
          focusNode: _emailFocus,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          onChanged: (_) => _clearEmailError(),
          decoration: InputDecoration(
            hintText: 'example@mail.ru',
            hintStyle: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 13,
            ),
            errorText: _emailError,
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _onChangeEmailPressed,
            child: Text(
              'Change Email?',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCodeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Enter code from email',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: kAccentColor,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _codeController,
          focusNode: _codeFocus,
          keyboardType: TextInputType.number,
          maxLength: 6,
          onChanged: (_) => _clearCodeError(),
          decoration: InputDecoration(
            counterText: '',
            errorText: _codeError,
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _backToEmail,
            child: Text(
              'Change Email?',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMainButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: (_loading || (_isEmailStep && _emailLocked))
            ? null
            : () {
                if (_isEmailStep) {
                  _sendCode();
                } else {
                  _confirmCode();
                }
              },
        child: _loading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text('Login'),
      ),
    );
  }

  Widget _buildOrDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.grey.shade300)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Or Login with',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
        ),
        Expanded(child: Divider(color: Colors.grey.shade300)),
      ],
    );
  }

  Widget _buildGoogleButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _loading ? null : _signInWithGoogle,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          side: BorderSide(color: Colors.grey.shade300),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: _buildGoogleIcon(),
        label: const Text('Google'),
      ),
    );
  }


  Widget _buildGoogleIcon() {
    return Image.network(
      'https://developers.google.com/identity/images/g-logo.png',
      height: 20,
      errorBuilder: (_, __, ___) {
        return Text(
          'G',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.blue.shade700,
          ),
        );
      },
    );
  }

  Widget _buildSignUpLink() {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        children: [
          Text(
            "You Don't have an account? ",
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
          GestureDetector(
            onTap: () {},
            child: const Text(
              'Sign up',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: kAccentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
