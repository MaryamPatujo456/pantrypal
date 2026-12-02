import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../providers/auth_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import 'auth_header.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final error = await context.read<AuthProvider>().sendPasswordReset(_email.text);
    if (!mounted) return;
    if (error != null) {
      showSnack(context, error, isError: true);
    } else {
      setState(() => _sent = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isBusy;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSizes.lg, 0, AppSizes.lg, AppSizes.lg),
          child: _sent
              ? Column(
                  children: [
                    const SizedBox(height: AppSizes.xl),
                    Container(
                      width: 96,
                      height: 96,
                      decoration: const BoxDecoration(
                          color: AppColors.sageLight, shape: BoxShape.circle),
                      child: const Icon(Icons.mark_email_read_outlined,
                          size: 48, color: AppColors.sageDeep),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    Text('Check your inbox', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      'If an account exists for ${_email.text.trim()}, we have sent a link to reset your password. Check your spam folder too.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textMuted, height: 1.5),
                    ),
                    const SizedBox(height: AppSizes.xl),
                    PrimaryButton(
                      label: 'Back to Sign In',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                )
              : Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AuthHeader(
                        title: 'Forgot password?',
                        subtitle: "Enter your email and we'll send you a reset link",
                        logoSize: 64,
                      ),
                      const SizedBox(height: AppSizes.xl),
                      AppTextField(
                        label: 'Email',
                        controller: _email,
                        prefixIcon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        validator: Validators.email,
                      ),
                      const SizedBox(height: AppSizes.lg),
                      PrimaryButton(label: 'Send Reset Link', isLoading: busy, onPressed: _submit),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
