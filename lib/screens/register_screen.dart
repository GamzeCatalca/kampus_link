import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const Color _primaryColor = Color(0xFF545D96);
  static const Color _primaryHoverColor = Color(0xFF454D80);
  static const Color _backgroundColor = Color(0xFFF5F3FC);
  static const Color _cardColor = Color(0xFFFCFAFF);
  static const Color _textColor = Color(0xFF20212A);
  static const Color _borderColor = Color(0xFFD7D3E2);

  final GlobalKey<FormState> _stepOneFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _stepTwoFormKey = GlobalKey<FormState>();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // 2. Aşama – Kulüp Temsilcisi alanları
  final TextEditingController _clubNameController = TextEditingController();
  final TextEditingController _customRoleController = TextEditingController();
  final TextEditingController _verificationInfoController =
      TextEditingController();
  final TextEditingController _documentReferenceController =
      TextEditingController();

  static const List<String> _clubCategories = [
    'Teknoloji ve Yazılım',
    'Kültür ve Sanat',
    'Spor ve Doğa',
    'Kariyer ve Girişimcilik',
    'Sosyal Sorumluluk',
    'Diğer',
  ];

  static const List<String> _representativeRoles = [
    'Başkan',
    'Başkan Yardımcısı',
    'Yönetim Kurulu Üyesi',
    'Genel Sekreter',
    'Etkinlik Koordinatörü',
    'Diğer',
  ];

  int _currentStep = 0; // 0: Hesap Bilgileri, 1: Kulüp Bilgileri
  String _selectedRole = 'STUDENT';
  String _selectedClubCategory = _clubCategories.first;
  String _selectedRepresentativeRole = _representativeRoles.first;

  bool _acceptedTerms = false;
  bool _readKvkkNotice = false;
  bool _marketingConsent = false;
  String? _consentError;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _registrationCompleted = false;
  String? _registeredEmail;
  String? _errorMessage;
  List<Map<String, dynamic>> _universities = [];
  int? _selectedUniversityId;
  bool _isLoadingUniversities = true;
  String? _universityLoadError;

  bool get _isClubRep => _selectedRole == 'CLUB_REP';
  bool get _isCustomRepresentativeRole =>
      _selectedRepresentativeRole == 'Diğer';

  bool get _hasMinLength => _passwordController.text.length >= 8;
  bool get _hasUppercase =>
      RegExp(r'[A-ZÇĞİÖŞÜ]').hasMatch(_passwordController.text);
  bool get _hasDigit => RegExp(r'[0-9]').hasMatch(_passwordController.text);

  int get _metPasswordRuleCount {
    int count = 0;
    if (_hasMinLength) count++;
    if (_hasUppercase) count++;
    if (_hasDigit) count++;
    return count;
  }

  bool get _showPasswordMismatch {
    final confirm = _confirmPasswordController.text;
    if (confirm.isEmpty) {
      return false;
    }
    return confirm != _passwordController.text;
  }

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onPasswordChanged);
    _confirmPasswordController.addListener(_onConfirmPasswordChanged);
    _loadUniversities();
  }

  Future<void> _loadUniversities() async {
    setState(() {
      _isLoadingUniversities = true;
      _universityLoadError = null;
    });

    try {
      final response = await ApiService.get(ApiConfig.universitiesEndpoint);

      dynamic rawItems;

      if (response is List) {
        rawItems = response;
      } else if (response is Map) {
        rawItems =
            response['results'] ?? response['value'] ?? response['data'] ?? [];
      } else {
        rawItems = [];
      }

      if (rawItems is! List) {
        throw Exception('Üniversite listesi geçersiz formatta.');
      }

      final universities = rawItems
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((item) => item['id'] != null && item['name'] != null)
          .toList();

      if (!mounted) return;

      setState(() {
        _universities = universities;
        _isLoadingUniversities = false;
        _selectedUniversityId = null;

        if (universities.isEmpty) {
          _universityLoadError =
              'Henüz kayıt yapılabilecek aktif üniversite bulunamadı.';
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingUniversities = false;
        _universityLoadError = 'Üniversiteler yüklenemedi. Tekrar deneyin.';
      });
    }
  }

  void _onPasswordChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onConfirmPasswordChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _passwordController.removeListener(_onPasswordChanged);
    _confirmPasswordController.removeListener(_onConfirmPasswordChanged);
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _clubNameController.dispose();
    _customRoleController.dispose();
    _verificationInfoController.dispose();
    _documentReferenceController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String fieldName) {
    if ((value ?? '').trim().isEmpty) {
      return '$fieldName boş bırakılamaz.';
    }
    return null;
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
    if (password.length < 8) {
      return 'Şifre en az 8 karakter olmalıdır.';
    }
    if (!RegExp(r'[A-ZÇĞİÖŞÜ]').hasMatch(password)) {
      return 'Şifre en az 1 büyük harf içermelidir.';
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return 'Şifre en az 1 rakam içermelidir.';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if ((value ?? '').isEmpty) {
      return 'Şifre tekrar alanı boş bırakılamaz.';
    }
    if ((value ?? '') != _passwordController.text) {
      return 'Şifreler eşleşmiyor.';
    }
    return null;
  }

  bool _validateConsents() {
    if (!_acceptedTerms || !_readKvkkNotice) {
      setState(() {
        _consentError =
            'Devam etmek için Kullanım Koşulları\'nı kabul etmeli ve KVKK Aydınlatma Metni\'ni okuduğunuzu onaylamalısınız.';
      });
      return false;
    }
    setState(() {
      _consentError = null;
    });
    return true;
  }

  void _goToNextStep() {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
    });

    final isValid = _stepOneFormKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    setState(() {
      _currentStep = 1;
    });
  }

  void _goToPreviousStep() {
    if (_isLoading) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _consentError = null;
      _currentStep = 0;
    });
  }

  String _formatRegistrationError(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    final lower = raw.toLowerCase();
    if (lower.contains('already exists') ||
        lower.contains('zaten kayıtlı') ||
        lower.contains('unique')) {
      return 'Bu e-posta adresi zaten kayıtlı.';
    }
    if (raw.isNotEmpty) {
      return raw;
    }
    return 'Kayıt işlemi tamamlanamadı. Bilgilerinizi kontrol edin.';
  }

  Future<void> _submitRegistration() async {
    if (_isLoading) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
    });

    // Öğrenci kaydında ilk adım hâlâ ekranda olduğu için doğrula.
    // Kulüp temsilcisinde ilk adım, ikinci adıma geçerken
    // zaten doğrulanmış durumda. Tekrar doğrulamaya çalışma.
    if (!_isClubRep) {
      final stepOneValid = _stepOneFormKey.currentState?.validate() ?? false;

      if (!stepOneValid) {
        return;
      }
    }

    // Kulüp temsilcisi için yalnızca mevcut ikinci adımı doğrula.
    if (_isClubRep) {
      final stepTwoValid = _stepTwoFormKey.currentState?.validate() ?? false;

      if (!stepTwoValid) {
        return;
      }
    }

    if (!_validateConsents()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final resolvedRepresentativeRole = _isCustomRepresentativeRole
        ? _customRoleController.text.trim()
        : _selectedRepresentativeRole;

    try {
      await AuthService.register(
        email: _emailController.text,
        password: _passwordController.text,
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        role: _selectedRole,
        universityId: _selectedUniversityId!,
        clubName: _isClubRep ? _clubNameController.text : null,
        clubCategory: _isClubRep ? _selectedClubCategory : null,
        representativeRole: _isClubRep ? resolvedRepresentativeRole : null,
        verificationNote: _isClubRep ? _verificationInfoController.text : null,
        verificationDocumentRef: _isClubRep
            ? _documentReferenceController.text
            : null,
        acceptedTerms: _acceptedTerms,
        readKvkkNotice: _readKvkkNotice,
        marketingConsent: _marketingConsent,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _registeredEmail = _emailController.text.trim();
        _registrationCompleted = true;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = _formatRegistrationError(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _openLegalTextDialog({required String title, required String content}) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: _borderColor),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: _textColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Text(
              content,
              style: TextStyle(
                color: _textColor.withValues(alpha: 0.82),
                height: 1.45,
              ),
            ),
          ),
          actions: [
            FilledButton(
              style: _buildPrimaryButtonStyle(),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Kapat'),
            ),
          ],
        );
      },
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
    IconData? prefixIcon,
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
      prefixIcon: prefixIcon != null
          ? Icon(
              prefixIcon,
              size: 20,
              color: _textColor.withValues(alpha: 0.74),
            )
          : null,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _cardColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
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

  Widget _buildTopBrandHeader(TextTheme textTheme) {
    return Row(
      children: [
        Material(
          color: _cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: _borderColor),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _isLoading
                ? null
                : () {
                    if (_registrationCompleted) {
                      Navigator.of(context).pop();
                    } else if (_currentStep == 1) {
                      _goToPreviousStep();
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
            child: const SizedBox(
              width: 42,
              height: 42,
              child: Icon(
                Icons.arrow_back_rounded,
                size: 20,
                color: _textColor,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _borderColor),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _primaryColor,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KampüsLink',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: _textColor,
                        ),
                      ),
                      Text(
                        'Yeni Üyelik & Hesap Oluşturma',
                        style: textTheme.labelSmall?.copyWith(
                          color: _textColor.withValues(alpha: 0.74),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    _isClubRep ? 'Kulüp' : 'Öğrenci',
                    style: textTheme.labelSmall?.copyWith(
                      color: _primaryColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepIndicator(TextTheme textTheme) {
    final stepOneActive = _currentStep == 0;
    final stepTwoActive = _currentStep == 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: _primaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: stepTwoActive
                      ? const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        )
                      : Text(
                          '1',
                          style: textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Hesap Bilgileri',
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: stepOneActive
                          ? _textColor
                          : _textColor.withValues(alpha: 0.72),
                      fontWeight: stepOneActive
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 15,
              color: _textColor.withValues(alpha: 0.62),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: stepTwoActive
                        ? _primaryColor
                        : _primaryColor.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '2',
                    style: textTheme.labelSmall?.copyWith(
                      color: stepTwoActive ? Colors.white : _primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Kulüp Bilgileri',
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: stepTwoActive
                          ? _textColor
                          : _textColor.withValues(alpha: 0.68),
                      fontWeight: stepTwoActive
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordChecklist(TextTheme textTheme) {
    final completedCount = _metPasswordRuleCount;
    final allMet = completedCount == 3;
    final statusColor = allMet ? Colors.green.shade700 : _primaryColor;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: allMet ? Colors.green.shade300 : _borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Şifre Kriterleri',
                style: textTheme.labelMedium?.copyWith(
                  color: _textColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$completedCount / 3',
                  style: textTheme.labelSmall?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: completedCount / 3,
              minHeight: 5,
              backgroundColor: _borderColor.withValues(alpha: 0.65),
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: 8),
          _buildPasswordChecklistRow(
            met: _hasMinLength,
            text: 'En az 8 karakter',
            textTheme: textTheme,
          ),
          _buildPasswordChecklistRow(
            met: _hasUppercase,
            text: 'En az 1 büyük harf',
            textTheme: textTheme,
          ),
          _buildPasswordChecklistRow(
            met: _hasDigit,
            text: 'En az 1 rakam',
            textTheme: textTheme,
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordChecklistRow({
    required bool met,
    required String text,
    required TextTheme textTheme,
  }) {
    final activeColor = Colors.green.shade700;
    final inactiveColor = _textColor.withValues(alpha: 0.74);

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: met ? activeColor : _cardColor,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: met ? activeColor : _borderColor,
                width: 1.4,
              ),
            ),
            child: Icon(
              Icons.check_rounded,
              size: 13,
              color: met ? Colors.white : Colors.transparent,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: textTheme.bodySmall?.copyWith(
              color: met ? activeColor : inactiveColor,
              fontWeight: met ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegalConsentsSection(TextTheme textTheme) {
    final errorColor = Theme.of(context).colorScheme.error;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _consentError != null ? errorColor : _borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildConsentCheckboxRow(
            value: _acceptedTerms,
            onChanged: _isLoading
                ? null
                : (val) {
                    setState(() {
                      _acceptedTerms = val ?? false;
                      if (_acceptedTerms && _readKvkkNotice) {
                        _consentError = null;
                      }
                    });
                  },
            label: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                GestureDetector(
                  onTap: () => _openLegalTextDialog(
                    title: 'Kullanım Koşulları ve Gizlilik Politikası',
                    content:
                        'KampüsLink platformu üniversite öğrencileri ve kulüplerinin etkinliklerini yönetmesi amacıyla sunulmaktadır. Hesap güvenliğiniz ve topluluk kurallarına uyum kullanıcı sorumluluğundadır. Nihai metinler hukuk danışmanı onayı sonrası güncellenir.',
                  ),
                  child: const Text(
                    'Kullanım Koşulları\'nı ve Gizlilik Politikası\'nı',
                    style: TextStyle(
                      color: _primaryColor,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                Text(
                  ' kabul ediyorum. *',
                  style: textTheme.bodySmall?.copyWith(color: _textColor),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          _buildConsentCheckboxRow(
            value: _readKvkkNotice,
            onChanged: _isLoading
                ? null
                : (val) {
                    setState(() {
                      _readKvkkNotice = val ?? false;
                      if (_acceptedTerms && _readKvkkNotice) {
                        _consentError = null;
                      }
                    });
                  },
            label: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                GestureDetector(
                  onTap: () => _openLegalTextDialog(
                    title: 'KVKK Aydınlatma Metni',
                    content:
                        '6698 sayılı Kişisel Verilerin Korunması Kanunu kapsamında ad, soyad, üniversite e-postası ve kulüp temsilciliği bilgileriniz yalnızca üyelik ve etkinlik yönetimi süreçleri için işlenir. Aydınlatma metni onayı ticari ileti açık rızasından bağımsızdır.',
                  ),
                  child: const Text(
                    'KVKK Aydınlatma Metni\'ni',
                    style: TextStyle(
                      color: _primaryColor,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                Text(
                  ' okudum. *',
                  style: textTheme.bodySmall?.copyWith(color: _textColor),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          _buildConsentCheckboxRow(
            value: _marketingConsent,
            onChanged: _isLoading
                ? null
                : (val) {
                    setState(() {
                      _marketingConsent = val ?? false;
                    });
                  },
            label: Text(
              'Kampüs etkinlikleri ve kulüp duyuruları hakkında bilgilendirme iletileri almak istiyorum. (İsteğe bağlı)',
              style: textTheme.bodySmall?.copyWith(
                color: _textColor.withValues(alpha: 0.82),
              ),
            ),
          ),
          if (_consentError != null) ...[
            const SizedBox(height: 8),
            Text(
              _consentError!,
              style: textTheme.bodySmall?.copyWith(
                color: errorColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            '* Zorunlu alanlar. Nihai hukuki metinler veri sorumlusu ve hukuk danışmanı incelemesiyle kesinleştirilmelidir.',
            style: textTheme.labelSmall?.copyWith(
              color: _textColor.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsentCheckboxRow({
    required bool value,
    required ValueChanged<bool?>? onChanged,
    required Widget label,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onChanged == null ? null : () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: Checkbox(
                value: value,
                onChanged: onChanged,
                activeColor: _primaryColor,
                side: const BorderSide(color: _borderColor, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: label,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepOneForm(TextTheme textTheme) {
    return Form(
      key: _stepOneFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Hesap Türü',
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: _textColor.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment<String>(
                value: 'STUDENT',
                label: Text('Öğrenci'),
                icon: Icon(Icons.person_outline_rounded),
              ),
              ButtonSegment<String>(
                value: 'CLUB_REP',
                label: Text('Kulüp Temsilcisi'),
                icon: Icon(Icons.groups_outlined),
              ),
            ],
            selected: <String>{_selectedRole},
            onSelectionChanged: _isLoading
                ? null
                : (Set<String> newSelection) {
                    setState(() {
                      _selectedRole = newSelection.first;
                      _currentStep = 0;
                      _errorMessage = null;
                      _consentError = null;
                    });
                  },
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return _primaryColor;
                }
                return _cardColor;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return _textColor;
              }),
              side: const WidgetStatePropertyAll(
                BorderSide(color: _borderColor),
              ),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 18),

          DropdownButtonFormField<int>(
            value: _selectedUniversityId,
            isExpanded: true,
            decoration: _buildInputDecoration(
              labelText: 'Üniversite',
              prefixIcon: Icons.account_balance_outlined,
            ),
            hint: Text(
              _isLoadingUniversities
                  ? 'Üniversiteler yükleniyor...'
                  : 'Üniversitenizi seçin',
            ),
            items: _universities.map((university) {
              final id = int.parse(university['id'].toString());

              return DropdownMenuItem<int>(
                value: id,
                child: Text(
                  university['name'].toString(),
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged:
                _isLoading || _isLoadingUniversities || _universities.isEmpty
                ? null
                : (value) {
                    setState(() {
                      _selectedUniversityId = value;
                    });
                  },
            validator: (value) {
              if (value == null) {
                return 'Lütfen üniversitenizi seçin.';
              }
              return null;
            },
          ),

          if (_universityLoadError != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _universityLoadError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _isLoadingUniversities ? null : _loadUniversities,
                  child: const Text('Tekrar Dene'),
                ),
              ],
            ),
          ],

          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _firstNameController,
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                  style: const TextStyle(color: _textColor),
                  validator: (v) => _validateRequired(v, 'Ad'),
                  decoration: _buildInputDecoration(labelText: 'Ad'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _lastNameController,
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                  style: const TextStyle(color: _textColor),
                  validator: (v) => _validateRequired(v, 'Soyad'),
                  decoration: _buildInputDecoration(labelText: 'Soyad'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            enabled: !_isLoading,
            style: const TextStyle(color: _textColor),
            validator: _validatePassword,
            decoration: _buildInputDecoration(
              labelText: 'Şifre',
              prefixIcon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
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
          _buildPasswordChecklist(textTheme),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            enabled: !_isLoading,
            style: const TextStyle(color: _textColor),
            validator: _validateConfirmPassword,
            onFieldSubmitted: (_) {
              if (_isClubRep) {
                _goToNextStep();
              } else {
                _submitRegistration();
              }
            },
            decoration: _buildInputDecoration(
              labelText: 'Şifre Tekrar',
              prefixIcon: Icons.lock_outline_rounded,
            ),
          ),
          if (_showPasswordMismatch)
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 6),
              child: Text(
                'Şifreler eşleşmiyor.',
                style: textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (!_isClubRep) ...[
            const SizedBox(height: 18),
            _buildLegalConsentsSection(textTheme),
          ],
          const SizedBox(height: 22),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _isLoading
                  ? null
                  : (_isClubRep ? _goToNextStep : _submitRegistration),
              style: _buildPrimaryButtonStyle(),
              child: _isLoading
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text('Kaydediliyor...'),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_isClubRep ? 'Devam Et' : 'Kaydı Tamamla'),
                        if (_isClubRep) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepTwoForm(TextTheme textTheme) {
    return Form(
      key: _stepTwoFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _clubNameController,
            textInputAction: TextInputAction.next,
            enabled: !_isLoading,
            style: const TextStyle(color: _textColor),
            validator: (v) => _validateRequired(v, 'Kulübün tam adı'),
            decoration: _buildInputDecoration(
              labelText: 'Kulübün Tam Adı',
              hintText: 'Örn. Beykoz Yapay Zeka ve Robotik Kulübü',
              prefixIcon: Icons.groups_2_outlined,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedClubCategory,
            dropdownColor: _cardColor,
            style: const TextStyle(color: _textColor),
            decoration: _buildInputDecoration(
              labelText: 'Kulüp Kategorisi',
              prefixIcon: Icons.category_outlined,
            ),
            items: _clubCategories
                .map(
                  (category) => DropdownMenuItem<String>(
                    value: category,
                    child: Text(category),
                  ),
                )
                .toList(),
            onChanged: _isLoading
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _selectedClubCategory = value;
                      });
                    }
                  },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedRepresentativeRole,
            dropdownColor: _cardColor,
            style: const TextStyle(color: _textColor),
            decoration: _buildInputDecoration(
              labelText: 'Temsilcilik Görevi',
              prefixIcon: Icons.badge_outlined,
            ),
            items: _representativeRoles
                .map(
                  (role) =>
                      DropdownMenuItem<String>(value: role, child: Text(role)),
                )
                .toList(),
            onChanged: _isLoading
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _selectedRepresentativeRole = value;
                      });
                    }
                  },
          ),
          if (_isCustomRepresentativeRole) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _customRoleController,
              textInputAction: TextInputAction.next,
              enabled: !_isLoading,
              style: const TextStyle(color: _textColor),
              validator: (v) => _isCustomRepresentativeRole
                  ? _validateRequired(v, 'Görev unvanı')
                  : null,
              decoration: _buildInputDecoration(
                labelText: 'Görev Unvanını Yazın',
                hintText: 'Örn. Sosyal Medya ve İletişim Sorumlusu',
                prefixIcon: Icons.edit_outlined,
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextFormField(
            controller: _verificationInfoController,
            maxLines: 2,
            textInputAction: TextInputAction.next,
            enabled: !_isLoading,
            style: const TextStyle(color: _textColor),
            validator: (v) => _validateRequired(v, 'Doğrulama bilgisi'),
            decoration: _buildInputDecoration(
              labelText: 'Doğrulama Açıklaması',
              hintText:
                  'Kulüp danışman hocası adı veya yönetim kurulu karar bilgisi',
              prefixIcon: Icons.verified_user_outlined,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _documentReferenceController,
            textInputAction: TextInputAction.done,
            enabled: !_isLoading,
            style: const TextStyle(color: _textColor),
            onFieldSubmitted: (_) => _submitRegistration(),
            decoration: _buildInputDecoration(
              labelText:
                  'Görev Belgesi Bağlantısı / Referans No (İsteğe Bağlı)',
              hintText: 'Drive belge linki veya SKS onay numarası',
              prefixIcon: Icons.attach_file_rounded,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _borderColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.mark_email_read_outlined,
                  size: 18,
                  color: _primaryColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Başvurunuz manuel incelemeye alınır; gerekli görülürse ek belge talep edilir ve inceleme sonunda onay veya ret bildirimi gönderilir.',
                    style: textTheme.bodySmall?.copyWith(
                      color: _textColor.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _buildLegalConsentsSection(textTheme),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : _goToPreviousStep,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _textColor,
                      side: const BorderSide(color: _borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Geri'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 4,
                child: SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _isLoading ? null : _submitRegistration,
                    style: _buildPrimaryButtonStyle(),
                    child: _isLoading
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text('Kaydediliyor...'),
                            ],
                          )
                        : const Text('Kaydı Tamamla'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRegistrationSuccessCard(TextTheme textTheme) {
    final emailText = (_registeredEmail ?? _emailController.text).trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _primaryColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(
            Icons.mark_email_read_rounded,
            size: 30,
            color: _primaryColor,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Hesabın oluşturuldu, e-postanı doğrula',
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: _textColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          emailText.isNotEmpty
              ? '$emailText adresine bir doğrulama bağlantısı gönderdik. Hesabını aktifleştirmek için gelen kutunu kontrol et.'
              : 'Üniversite e-posta adresine bir doğrulama bağlantısı gönderdik. Hesabını aktifleştirmek için gelen kutunu kontrol et.',
          style: textTheme.bodyMedium?.copyWith(
            color: _textColor.withValues(alpha: 0.8),
            height: 1.45,
          ),
        ),
        if (_isClubRep) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _borderColor),
            ),
            child: Text(
              'Kulüp temsilcisi kaydın e-posta doğrulamasının ardından manuel incelemeye alınacak; sonuç onay veya ret bildirimi olarak iletilecektir.',
              style: textTheme.bodySmall?.copyWith(
                color: _textColor.withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
        const SizedBox(height: 22),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: _buildPrimaryButtonStyle(),
            child: const Text('Giriş Ekranına Dön'),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () async {
            if (emailText.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  content: const Text(
                    'Doğrulama bağlantısı yeniden gönderildi.',
                  ),
                ),
              );
              return;
            }
            try {
              await AuthService.resendVerificationEmail(emailText);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  content: Text(
                    'Doğrulama bağlantısı $emailText adresine yeniden gönderildi.',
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
          style: TextButton.styleFrom(
            foregroundColor: _primaryColor,
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
          child: const Text('Doğrulama E-postasını Tekrar Gönder'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final showStepIndicator = !_registrationCompleted && _isClubRep;
    final isSecondStep =
        !_registrationCompleted && _isClubRep && _currentStep == 1;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTopBrandHeader(textTheme),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: _cardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: _registrationCompleted
                          ? _buildRegistrationSuccessCard(textTheme)
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  isSecondStep
                                      ? 'Kulüp Bilgileri'
                                      : 'KampüsLink\'e Katıl',
                                  style: textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    color: _textColor,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isSecondStep
                                      ? 'Temsil ettiğin kulübü ve doğrulama detaylarını gir'
                                      : 'Öğrenci veya kulüp temsilcisi hesabını oluştur',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: _textColor.withValues(alpha: 0.78),
                                  ),
                                ),
                                if (showStepIndicator) ...[
                                  const SizedBox(height: 16),
                                  _buildStepIndicator(textTheme),
                                ],
                                const SizedBox(height: 20),
                                if (_errorMessage != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: colorScheme.errorContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.error_outline_rounded,
                                          size: 20,
                                          color: colorScheme.onErrorContainer,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _errorMessage!,
                                            style: textTheme.bodySmall
                                                ?.copyWith(
                                                  color: colorScheme
                                                      .onErrorContainer,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                isSecondStep
                                    ? _buildStepTwoForm(textTheme)
                                    : _buildStepOneForm(textTheme),
                                const SizedBox(height: 14),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Zaten hesabın var mı?',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: _textColor.withValues(
                                          alpha: 0.78,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _isLoading
                                          ? null
                                          : () => Navigator.of(context).pop(),
                                      style: TextButton.styleFrom(
                                        foregroundColor: _primaryColor,
                                        textStyle: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      child: const Text('Giriş Yap'),
                                    ),
                                  ],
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
      ),
    );
  }
}
