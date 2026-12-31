import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/guardx_components.dart';

enum _AuthMode { login, register, phoneOtp, forgot }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  final _resetTokenCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  _AuthMode _mode = _AuthMode.login;
  bool _obscure = true;
  bool _otpRequested = false;
  bool _recoveryRequested = false;
  bool _busyLocal = false;
  String? _infoMessage;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _pwCtrl.dispose();
    _resetTokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ctrl = ref.read(authControllerProvider.notifier);
    bool ok = false;
    if (_mode == _AuthMode.login) {
      ok = await ctrl.login(_emailCtrl.text, _pwCtrl.text);
    } else if (_mode == _AuthMode.register) {
      ok = await ctrl.register(_nameCtrl.text, _emailCtrl.text, _pwCtrl.text);
    }
    if (ok && mounted) {
      context.go('/home');
    }
  }

  Future<void> _requestOtp() async {
    if (_phoneCtrl.text.trim().length < 7) {
      setState(() => _infoMessage = 'Enter a valid phone number including country code (e.g. +91...).');
      return;
    }
    setState(() {
      _busyLocal = true;
      _infoMessage = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        '/auth/otp/request',
        data: {'phone': _phoneCtrl.text.trim(), 'full_name': _nameCtrl.text.trim()},
      );
      setState(() {
        _otpRequested = true;
        _infoMessage = res.data['message']?.toString() ?? 'OTP challenge created.';
      });
    } on DioException catch (e) {
      setState(() => _infoMessage = formatApiError(e, fallback: 'Could not request OTP.'));
    } finally {
      if (mounted) setState(() => _busyLocal = false);
    }
  }

  Future<void> _verifyOtp() async {
    setState(() {
      _busyLocal = true;
      _infoMessage = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        '/auth/otp/verify',
        data: {
          'phone': _phoneCtrl.text.trim(),
          'code': _otpCtrl.text.trim(),
          'full_name': _nameCtrl.text.trim(),
        },
      );
      await ref.read(tokenStoreProvider).saveTokens(
            access: res.data['access_token'] as String,
            refresh: res.data['refresh_token'] as String,
          );
      await ref.read(authControllerProvider.notifier).restoreSession();
      if (mounted) context.go('/home');
    } on DioException catch (e) {
      setState(() => _infoMessage = formatApiError(e, fallback: 'Invalid or expired OTP code.'));
    } finally {
      if (mounted) setState(() => _busyLocal = false);
    }
  }

  Future<void> _requestRecovery() async {
    if (!_emailCtrl.text.contains('@')) {
      setState(() => _infoMessage = 'Enter a valid email address first.');
      return;
    }
    setState(() {
      _busyLocal = true;
      _infoMessage = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        '/auth/recovery/request',
        data: {'email': _emailCtrl.text.trim()},
      );
      setState(() {
        _recoveryRequested = true;
        _infoMessage = res.data['message']?.toString() ?? 'Recovery request processed.';
      });
    } on DioException catch (e) {
      setState(() => _infoMessage = formatApiError(e, fallback: 'Could not start recovery.'));
    } finally {
      if (mounted) setState(() => _busyLocal = false);
    }
  }

  Future<void> _confirmRecovery() async {
    if (_resetTokenCtrl.text.trim().length < 16 || _pwCtrl.text.length < 8) {
      setState(() => _infoMessage = 'Enter a valid recovery token and a new password (8+ characters).');
      return;
    }
    setState(() {
      _busyLocal = true;
      _infoMessage = null;
    });
    try {
      await ref.read(apiClientProvider).post(
        '/auth/recovery/confirm',
        data: {
          'token': _resetTokenCtrl.text.trim(),
          'new_password': _pwCtrl.text,
        },
      );
      if (!mounted) return;
      setState(() {
        _mode = _AuthMode.login;
        _recoveryRequested = false;
        _resetTokenCtrl.clear();
        _pwCtrl.clear();
        _infoMessage = 'Password updated successfully. You can sign in now.';
      });
    } on DioException catch (e) {
      setState(() => _infoMessage = formatApiError(e, fallback: 'Invalid or expired recovery token.'));
    } finally {
      if (mounted) setState(() => _busyLocal = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: isDark ? const BoxDecoration(gradient: GuardXColors.heroGradient) : null,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (Navigator.of(context).canPop())
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        ref.read(authControllerProvider.notifier).continueAsGuest();
                        context.go('/home');
                      },
                      child: const Text('Browse as guest'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Center(child: GuardXLogo(size: 62)),
                const SizedBox(height: 12),
                Text(
                  _mode == _AuthMode.register
                      ? 'Create your GuardX account'
                      : _mode == _AuthMode.phoneOtp
                          ? 'Phone OTP Sign In'
                          : _mode == _AuthMode.forgot
                              ? 'Account recovery'
                              : 'Welcome back',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),

                // Mode Switcher
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Sign In'),
                      selected: _mode == _AuthMode.login,
                      onSelected: (_) {
                        ref.read(authControllerProvider.notifier).clearError();
                        setState(() {
                          _mode = _AuthMode.login;
                          _infoMessage = null;
                        });
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Create Account'),
                      selected: _mode == _AuthMode.register,
                      onSelected: (_) {
                        ref.read(authControllerProvider.notifier).clearError();
                        setState(() {
                          _mode = _AuthMode.register;
                          _infoMessage = null;
                        });
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Phone OTP'),
                      selected: _mode == _AuthMode.phoneOtp,
                      onSelected: (_) {
                        ref.read(authControllerProvider.notifier).clearError();
                        setState(() {
                          _mode = _AuthMode.phoneOtp;
                          _infoMessage = null;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (_mode == _AuthMode.phoneOtp)
                  PremiumCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Mobile Number (e.g. +919876543210)',
                            prefixIcon: Icon(Icons.phone_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_otpRequested) ...[
                          TextField(
                            controller: _otpCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: '6-digit OTP',
                              prefixIcon: Icon(Icons.pin_rounded),
                            ),
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: 'Verify OTP & Sign In',
                            loading: _busyLocal,
                            onPressed: _verifyOtp,
                          ),
                        ] else
                          PrimaryButton(
                            label: 'Send OTP',
                            loading: _busyLocal,
                            onPressed: _requestOtp,
                          ),
                      ],
                    ),
                  )
                else if (_mode == _AuthMode.forgot)
                  PremiumCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Account Email',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        PrimaryButton(
                          label: _recoveryRequested ? 'Resend Recovery Token' : 'Request Recovery Token',
                          loading: _busyLocal,
                          onPressed: _requestRecovery,
                        ),
                        const SizedBox(height: 14),
                        const Divider(),
                        const SizedBox(height: 10),
                        Text('Already have a recovery token?', style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _resetTokenCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Recovery Token',
                            prefixIcon: Icon(Icons.key_rounded),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _pwCtrl,
                          obscureText: _obscure,
                          decoration: InputDecoration(
                            labelText: 'New Password (8+ chars)',
                            prefixIcon: const Icon(Icons.lock_reset_rounded),
                            suffixIcon: IconButton(
                              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        PrimaryButton(
                          label: 'Reset Password',
                          color: GuardXColors.deepTeal,
                          foregroundColor: Colors.white,
                          loading: _busyLocal,
                          onPressed: _confirmRecovery,
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => setState(() => _mode = _AuthMode.login),
                          child: const Text('Back to Sign In'),
                        ),
                      ],
                    ),
                  )
                else
                  PremiumCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_mode == _AuthMode.register) ...[
                            TextFormField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your full name.' : null,
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                            validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email.' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _pwCtrl,
                            obscureText: _obscure,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                onPressed: () => setState(() => _obscure = !_obscure),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Enter your password.';
                              if (_mode == _AuthMode.register && v.length < 8) return 'Use at least 8 characters.';
                              return null;
                            },
                          ),
                          if (_mode == _AuthMode.login)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => setState(() => _mode = _AuthMode.forgot),
                                child: const Text('Forgot password?'),
                              ),
                            )
                          else
                            const SizedBox(height: 16),
                          if (auth.error != null) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(auth.error!, style: const TextStyle(color: GuardXColors.coralRed, fontSize: 12.5)),
                            ),
                          ],
                          PrimaryButton(
                            label: _mode == _AuthMode.register ? 'Create Account' : 'Sign In',
                            loading: auth.loading,
                            onPressed: _submitEmail,
                          ),
                        ],
                      ),
                    ),
                  ),

                if (_infoMessage != null) ...[
                  const SizedBox(height: 12),
                  PremiumCard(
                    padding: const EdgeInsets.all(12),
                    borderColor: GuardXColors.deepTeal.withValues(alpha: 0.5),
                    child: Text(_infoMessage!, style: Theme.of(context).textTheme.bodySmall),
                  ),
                ],

                const SizedBox(height: 18),
                Text(
                  'Server: $kGuardXApiBaseUrl',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.splineSansMono(fontSize: 10, color: GuardXColors.darkTextMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
