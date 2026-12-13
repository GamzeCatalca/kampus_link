import 'package:flutter/material.dart';

import '../models/auth_user.dart';
import '../services/auth_service.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final ValueChanged<AuthUser>? onLoginSuccess;

  const LoginScreen({super.key, this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _primaryColor = Color(0xFF545D96);
  static const Color _primaryHoverColor = Color(0xFF454D80);
  static const Color _backgroundColor = Color(0xFFF5F3FC);
  static const Color _cardColor = Color(0xFFFCFAFF);
  static const Color _textColor = Color(0xFF20212A);
  static const Color _borderColor = Color(0xFFD7D3E2);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _showVerificationBanner = false;
  String? _emailFieldError;
  String? _passwordFieldError;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_clearEmailBackendError);
    _passwordController.addListener(_clearPasswordBackendError);
  }

  void _clearEmailBackendError() {
    if ((_emailFieldError != null || _showVerificationBanner) && mounted) {
      setState(() {
        _emailFieldError = null;
        _showVerificationBanner = false;
      });
    }
  }

  void _clearPasswordBackendError() {
    if (_passwordFieldError != null && mounted) {
      setState(() {
        _passwordFieldError = null;
      });
    }
  }

  @override
  void dispose() {
    _emailController.removeListener(_clearEmailBackendError);
    _passwordController.removeListener(_clearPasswordBackendError);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Üniversite e-posta adresi boş bırakılamaz.';
    }
    if (!trimmed.contains('@') || !trimmed.contains('.')) {
      return 'Geçerli bir üniversite e-posta adresi girin.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Şifre boş bırakılamaz.';
    }
    if (password.length < 6) {
      return 'Şifre en az 6 karakter olmalıdır.';
    }
    return null;
  }

  void _applyBackendErrorToField(String rawMessage) {
    final lower = rawMessage.toLowerCase();

    if (lower.contains('doğrulanmamış') ||
        lower.contains('doğrula') ||
        lower.contains('verified') ||
        lower.contains('verification')) {
      _showVerificationBanner = true;
      _emailFieldError = 'Bu e-posta adresi henüz doğrulanmamış.';
      _passwordFieldError = null;
      return;
    }

    if (lower.contains('şifre') ||
        lower.contains('password') ||
        lower.contains('credentials') ||
        lower.contains('geçersiz')) {
      _passwordFieldError = 'Şifre yanlış. Lütfen tekrar kontrol edin.';
      _emailFieldError = null;
      return;
    }

    if (lower.contains('bulunamadı') ||
        lower.contains('not found') ||
        lower.contains('kayıtlı değil') ||
        lower.contains('user')) {
      _emailFieldError = 'Bu e-posta adresi ile kayıtlı hesap bulunamadı.';
      _passwordFieldError = null;
      return;
    }

    _passwordFieldError = rawMessage;
  }

  Future<void> _handleLogin() async {
    if (_isLoading) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _emailFieldError = null;
      _passwordFieldError = null;
      _showVerificationBanner = false;
    });

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = await AuthService.login(
        email: _emailController.text,
        password: _passwordController.text,
        rememberMe: _rememberMe,
      );

      if (!mounted) {
        return;
      }

      widget.onLoginSuccess?.call(user);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Text('Hoş geldin, ${user.displayName}.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      final message = error.toString().replaceFirst('Exception: ', '').trim();
      final resolvedMessage = message.isNotEmpty
          ? message
          : 'Şifre yanlış veya hesap doğrulanmamış.';

      setState(() {
        _applyBackendErrorToField(resolvedMessage);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _resendVerificationReminder() async {
    final targetEmail = _emailController.text.trim();
    if (targetEmail.isEmpty) {
      setState(() {
        _emailFieldError =
            'Doğrulama bağlantısı için önce e-posta adresini gir.';
      });
      return;
    }

    try {
      await AuthService.resendVerificationEmail(targetEmail);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Text(
            'Doğrulama bağlantısı $targetEmail adresine gönderildi.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '').trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
      );
    }
  }

  void _openForgotPasswordDialog() {
    final textTheme = Theme.of(context).textTheme;
    final resetEmailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    final resetFormKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: _borderColor),
          ),
          title: const Text(
            'Şifre Sıfırlama',
            style: TextStyle(color: _textColor, fontWeight: FontWeight.bold),
          ),
          content: Form(
            key: resetFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Şifre sıfırlama bağlantısı göndermek için üniversite e-posta adresini gir.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: _textColor.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: resetEmailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                  decoration: _buildInputDecoration(
                    labelText: 'Üniversite E-postası',
                    hintText: 'ornek@beykoz.edu.tr',
                    prefixIcon: Icons.alternate_email_rounded,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'İptal',
                style: TextStyle(color: _primaryColor),
              ),
            ),
            FilledButton(
              style: _buildPrimaryButtonStyle(),
              onPressed: () async {
                if (!(resetFormKey.currentState?.validate() ?? false)) {
                  return;
                }
                final targetEmail = resetEmailController.text.trim();
                Navigator.of(dialogContext).pop();
                try {
                  await AuthService.requestPasswordReset(targetEmail);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      content: Text(
                        '$targetEmail adresine sıfırlama bilgisi iletildi.',
                      ),
                    ),
                  );
                } catch (error) {
                  if (!mounted) return;
                  final message = error
                      .toString()
                      .replaceFirst('Exception: ', '')
                      .trim();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text(message),
                    ),
                  );
                }
              },
              child: const Text('Gönder'),
            ),
          ],
        );
      },
    ).whenComplete(resetEmailController.dispose);
  }

  void _openRegisterScreen() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, __, ___) => const RegisterScreen(),
        transitionsBuilder: (_, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  ButtonStyle _buildPrimaryButtonStyle() {
    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return _primaryColor.withValues(alpha: 0.45);
        }
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.focused)) {
          return _primaryHoverColor;
        }
        return _primaryColor;
      }),
      foregroundColor: const WidgetStatePropertyAll(Colors.white),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered)) {
          return _primaryHoverColor;
        }
        return Colors.white.withValues(alpha: 0.08);
      }),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String labelText,
    String? hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    final errorColor = Theme.of(context).colorScheme.error;

    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      labelStyle: TextStyle(color: _textColor.withValues(alpha: 0.78)),
      hintStyle: TextStyle(color: _textColor.withValues(alpha: 0.56)),
      floatingLabelStyle: const TextStyle(
        color: _primaryColor,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(
        prefixIcon,
        size: 20,
        color: _textColor.withValues(alpha: 0.74),
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _cardColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _primaryColor, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: errorColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: errorColor, width: 1.8),
      ),
    );
  }

  Widget _buildInlineFieldError(String message, TextTheme textTheme) {
    final errorColor = Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 15, color: errorColor),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(
                color: errorColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationReminderCard(TextTheme textTheme) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.mark_email_unread_outlined,
                size: 18,
                color: _primaryColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'E-posta doğrulama hatırlatması: Giriş yapabilmek için üniversite e-postana gelen doğrulama bağlantısını onaylaman gerekir.',
                  style: textTheme.bodySmall?.copyWith(
                    color: _textColor.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _isLoading ? null : _resendVerificationReminder,
              style: TextButton.styleFrom(
                foregroundColor: _primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Doğrulama E-postasını Tekrar Gönder',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _backgroundColor,
              _primaryColor.withValues(alpha: 0.04),
              _backgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: _cardColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _borderColor),
                        boxShadow: [
                          BoxShadow(
                            color: _textColor.withValues(alpha: 0.04),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: _primaryColor,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.school_rounded,
                              size: 24,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'KampüsLink',
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: _textColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Kampüs etkinliklerini keşfet, kulüplere katıl.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: _textColor.withValues(alpha: 0.78),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      decoration: BoxDecoration(
                        color: _cardColor,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: _borderColor),
                        boxShadow: [
                          BoxShadow(
                            color: _textColor.withValues(alpha: 0.05),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Tekrar Hoş Geldin',
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: _textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Hesabına giriş yap; rolüne göre ilgili alana yönlendirileceksin.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: _textColor.withValues(alpha: 0.76),
                                ),
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                enabled: !_isLoading,
                                style: const TextStyle(color: _textColor),
                                validator: _validateEmail,
                                decoration: _buildInputDecoration(
                                  labelText: 'Üniversite E-postası',
                                  hintText: 'ornek@beykoz.edu.tr',
                                  prefixIcon: Icons.alternate_email_rounded,
                                ),
                              ),
                              if (_emailFieldError != null)
                                _buildInlineFieldError(
                                  _emailFieldError!,
                                  textTheme,
                                ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                enabled: !_isLoading,
                                style: const TextStyle(color: _textColor),
                                validator: _validatePassword,
                                onFieldSubmitted: (_) => _handleLogin(),
                                decoration: _buildInputDecoration(
                                  labelText: 'Şifre',
                                  prefixIcon: Icons.lock_outline_rounded,
                                  suffixIcon: IconButton(
                                    onPressed: _isLoading
                                        ? null
                                        : () {
                                            setState(() {
                                              _obscurePassword =
                                                  !_obscurePassword;
                                            });
                                          },
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 20,
                                      color: _textColor.withValues(alpha: 0.74),
                                    ),
                                  ),
                                ),
                              ),
                              if (_passwordFieldError != null)
                                _buildInlineFieldError(
                                  _passwordFieldError!,
                                  textTheme,
                                ),
                              const SizedBox(height: 6),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                runSpacing: 4,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: _isLoading
                                        ? null
                                        : () {
                                            setState(() {
                                              _rememberMe = !_rememberMe;
                                            });
                                          },
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: Checkbox(
                                            value: _rememberMe,
                                            onChanged: _isLoading
                                                ? null
                                                : (value) {
                                                    setState(() {
                                                      _rememberMe =
                                                          value ?? true;
                                                    });
                                                  },
                                            activeColor: _primaryColor,
                                            side: const BorderSide(
                                              color: _borderColor,
                                              width: 1.5,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(5),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Beni hatırla',
                                          style: textTheme.bodySmall?.copyWith(
                                            color: _textColor.withValues(
                                              alpha: 0.82,
                                            ),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  TextButton(
                                    onPressed: _isLoading
                                        ? null
                                        : _openForgotPasswordDialog,
                                    style: TextButton.styleFrom(
                                      foregroundColor: _primaryColor,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 6,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      textStyle: textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    child: const Text('Şifremi Unuttum?'),
                                  ),
                                ],
                              ),
                              if (_showVerificationBanner)
                                _buildVerificationReminderCard(textTheme),
                              const SizedBox(height: 18),
                              SizedBox(
                                height: 52,
                                child: FilledButton(
                                  onPressed: _isLoading ? null : _handleLogin,
                                  style: _buildPrimaryButtonStyle(),
                                  child: _isLoading
                                      ? Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.4,
                                                color: colorScheme.onPrimary,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            const Text('Giriş Yapılıyor...'),
                                          ],
                                        )
                                      : const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text('Giriş Yap'),
                                            SizedBox(width: 8),
                                            Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 20,
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Hesabın yok mu?',
                          style: textTheme.bodyMedium?.copyWith(
                            color: _textColor.withValues(alpha: 0.78),
                          ),
                        ),
                        TextButton(
                          onPressed: _isLoading ? null : _openRegisterScreen,
                          style: TextButton.styleFrom(
                            foregroundColor: _primaryColor,
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          child: const Text('Kayıt Ol'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
