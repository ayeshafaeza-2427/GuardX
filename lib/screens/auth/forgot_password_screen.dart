import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/primary_button.dart';
import '../../providers/auth_provider.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _sent = false;

  void _onReset() async {
    if (_formKey.currentState!.validate()) {
      await ref
          .read(authServiceProvider)
          .sendPasswordReset(_emailController.text.trim());
      setState(() => _sent = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: _sent
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.mark_email_read_rounded,
                        size: 72, color: AppColors.safeGreen),
                    const SizedBox(height: 20),
                    const Text(
                      'Password Reset Link Sent',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'We have sent a password reset email to ${_emailController.text}. Please check your inbox.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.textSecondaryLight, fontSize: 15),
                    ),
                    const SizedBox(height: 32),
                    PrimaryButton(
                      text: 'Back to Login',
                      onPressed: () => context.pop(),
                    ),
                  ],
                )
              : Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      const Text(
                        'Forgot Password?',
                        style: TextStyle(
                            fontSize: 26, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Enter your registered email address to receive password reset instructions.',
                        style: TextStyle(
                            color: AppColors.textSecondaryLight, fontSize: 15),
                      ),
                      const SizedBox(height: 32),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: Validators.validateEmail,
                      ),
                      const SizedBox(height: 28),
                      PrimaryButton(
                        text: 'Send Reset Link',
                        onPressed: _onReset,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
