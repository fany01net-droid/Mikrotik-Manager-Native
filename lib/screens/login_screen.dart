import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/storage_service.dart';
import '../widgets/loading_indicator_m3e.dart';
import '../widgets/toast_banner.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDark;
  final VoidCallback? onLoginSuccess;

  const LoginScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDark,
    this.onLoginSuccess,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  late AnimationController _entranceCtrl;
  late AnimationController _shakeCtrl;

  late Animation<double> _logoFade;
  late Animation<double> _logoScale;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;
  late Animation<double> _formFade;
  late Animation<Offset> _formSlide;
  late Animation<double> _footerFade;

  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );

    _logoFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.80, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
      ),
    );

    _headerFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.15, 0.65, curve: Curves.easeOut),
    );
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.15, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    _formFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.28, 0.85, curve: Curves.easeOut),
    );
    _formSlide = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.28, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    _footerFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.50, 1.0, curve: Curves.easeOut),
    );

    _entranceCtrl.forward();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final isRemembered = await StorageService.getRememberMe();
    if (isRemembered) {
      final creds = await StorageService.getRememberedCredentials();
      final u = creds?['username']?.trim() ?? '';
      // Jika berisi username bypass atau kosong/dummy lama, bersihkan total
      if (u.toLowerCase() == 'bypass' || u.isEmpty || creds == null) {
        await StorageService.clearRememberedCredentials();
        if (mounted) {
          setState(() {
            _rememberMe = false;
            _usernameController.clear();
            _passwordController.clear();
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          _rememberMe = true;
          _usernameController.text = u;
          _passwordController.text = creds['password'] ?? '';
        });
        return;
      }
    }
    // Default: selalu kosongkan field username dan password
    if (mounted) {
      setState(() {
        _rememberMe = false;
        _usernameController.clear();
        _passwordController.clear();
      });
    }
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _shakeCtrl.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final inputUser = _usernameController.text.trim();
      final inputPass = _passwordController.text;

      final authUser = await StorageService.authenticate(inputUser, inputPass);

      if (authUser != null) {
        if (_rememberMe) {
          await StorageService.saveRememberedCredentials(inputUser, inputPass);
        } else {
          await StorageService.clearRememberedCredentials();
        }
        HapticFeedback.mediumImpact();

        if (!mounted) return;
        setState(() => _isLoading = false);

        ToastBanner.show(
          context,
          message:
              'Sign In berhasil sebagai ${authUser.username} (${authUser.roleDisplay}).',
          type: ToastType.success,
        );

        widget.onLoginSuccess?.call();
      } else {
        HapticFeedback.heavyImpact();

        if (!mounted) return;
        setState(() => _isLoading = false);
        _shakeCtrl.forward(from: 0);

        ToastBanner.show(
          context,
          message: 'Username atau password salah.',
          type: ToastType.error,
        );
      }
    } else {
      _shakeCtrl.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Stack(
          children: [
            // Centered clean modern login form
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 24.0,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: AnimatedBuilder(
                    animation: _shakeCtrl,
                    builder: (context, child) {
                      final shakeOffset =
                          math.sin(_shakeCtrl.value * math.pi * 4) *
                              (1.0 - _shakeCtrl.value) *
                              10.0;
                      return Transform.translate(
                        offset: Offset(shakeOffset, 0),
                        child: child,
                      );
                    },
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Animated Logo Badge
                          FadeTransition(
                            opacity: _logoFade,
                            child: ScaleTransition(
                              scale: _logoScale,
                              child: Center(
                                child: Card(
                                  elevation: widget.isDark ? 4 : 2,
                                  color: colorScheme.surfaceContainerHigh,
                                  surfaceTintColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    side: BorderSide(
                                      color: colorScheme.outlineVariant,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: SizedBox(
                                    width: 82,
                                    height: 82,
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Image.asset(
                                        'assets/icons/fnet_logo_badge.png',
                                        fit: BoxFit.contain,
                                        errorBuilder: (ctx, err, stack) => Icon(
                                          Icons.satellite_alt_rounded,
                                          size: 42,
                                          color: colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),

                          // 2. Animated Header Titles
                          FadeTransition(
                            opacity: _headerFade,
                            child: SlideTransition(
                              position: _headerSlide,
                              child: Column(
                                children: [
                                  Text(
                                    'Mikrotik Manager',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Masuk untuk mengelola router MikroTik.',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 30),

                          // 3. Animated Form Card Inputs
                          FadeTransition(
                            opacity: _formFade,
                            child: SlideTransition(
                              position: _formSlide,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextFormField(
                                    controller: _usernameController,
                                    keyboardType: TextInputType.text,
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      labelText: 'Username',
                                      prefixIcon: const Icon(
                                        Icons.person_outline_rounded,
                                      ),
                                      suffixIcon: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        child: _usernameController
                                                .text.isNotEmpty
                                            ? IconButton(
                                                key: const ValueKey('clear_u'),
                                                icon: const Icon(
                                                  Icons.clear_rounded,
                                                ),
                                                onPressed: () {
                                                  setState(() =>
                                                      _usernameController
                                                          .clear());
                                                },
                                              )
                                            : const SizedBox.shrink(
                                                key: ValueKey('no_clear_u'),
                                              ),
                                      ),
                                    ),
                                    onChanged: (_) => setState(() {}),
                                    validator: (val) {
                                      if (val == null || val.trim().isEmpty) {
                                        return 'Username tidak boleh kosong';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),

                                  TextFormField(
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) =>
                                        _isLoading ? null : _handleSignIn(),
                                    decoration: InputDecoration(
                                      labelText: 'Password',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline_rounded,
                                      ),
                                      suffixIcon: IconButton(
                                        icon: AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          child: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            key: ValueKey(_obscurePassword),
                                          ),
                                        ),
                                        onPressed: () {
                                          setState(() => _obscurePassword =
                                              !_obscurePassword);
                                        },
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null || val.isEmpty) {
                                        return 'Password tidak boleh kosong';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 10),

                                  // Remember Me Row
                                  InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => setState(
                                      () => _rememberMe = !_rememberMe,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                        horizontal: 4,
                                      ),
                                      child: Row(
                                        children: [
                                          Switch(
                                            value: _rememberMe,
                                            onChanged: (val) {
                                              setState(
                                                  () => _rememberMe = val);
                                            },
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Ingat saya',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              color: colorScheme.onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 22),

                                  // Sign In Button
                                  SizedBox(
                                    height: 52,
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                      ),
                                      onPressed:
                                          _isLoading ? null : _handleSignIn,
                                      child: AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        child: _isLoading
                                            ? SizedBox(
                                                key: const ValueKey('loading'),
                                                width: 20,
                                                height: 20,
                                                child: LoadingIndicatorM3E(
                                                  size: 20,
                                                  color: colorScheme.onPrimary,
                                                ),
                                              )
                                            : const Text(
                                                'Masuk',
                                                key: ValueKey('label'),
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),

                          // 4. Subtle Footer
                          FadeTransition(
                            opacity: _footerFade,
                            child: Column(
                              children: [
                                Divider(
                                  color: colorScheme.outlineVariant
                                      .withValues(alpha: 0.45),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  '© 2026 M. Ihwan • FNet MikroTik Monitor',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Minimal floating theme toggle button at top-right (no AppBar)
            Positioned(
              top: 8,
              right: 12,
              child: FadeTransition(
                opacity: _logoFade,
                child: IconButton.filledTonal(
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Icon(
                      widget.isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      key: ValueKey(widget.isDark),
                    ),
                  ),
                  tooltip: 'Ganti Tema',
                  onPressed: widget.onToggleTheme,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
