import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import 'auth_provider.dart';

class StaffLoginScreen extends ConsumerStatefulWidget {
  const StaffLoginScreen({super.key});

  @override
  ConsumerState<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends ConsumerState<StaffLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _submitting = false;
  bool _obscurePassword = true;
  String? _error;
  Map<String, List<String>> _fieldErrors = const {};

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _fieldError(String key) {
    final errors = _fieldErrors[key];
    return (errors != null && errors.isNotEmpty) ? errors.first : null;
  }

  Future<void> _handleLogin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
      _fieldErrors = const {};
    });

    try {
      await ref.read(authProvider.notifier).login(
            email: _emailController.text,
            password: _passwordController.text,
          );
      if (!mounted) return;
      context.go('/staff/dashboard');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = e.fieldErrors;
        _error = e.firstValidationError ?? e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unable to sign in. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ResponsiveCenter(
              maxWidth: 640,
              padding: const EdgeInsets.all(AppSpace.x6),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: AppCard(
                  padding: const EdgeInsets.all(AppSpace.x6),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              'assets/images/icon-golden.png',
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              semanticLabel: 'Virtual Queue logo',
                              errorBuilder: (_, __, ___) => Container(
                                width: 48,
                                height: 48,
                                color: t.accent,
                                child: Icon(
                                  Icons.badge_outlined,
                                  color: t.onAccent,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.x4),
                        Text(
                          'Staff sign in',
                          style: context.textStyles.headlineSmall,
                        ),
                        const SizedBox(height: AppSpace.x2),
                        Text(
                          'Manage live queues, add walk-ins, and print your QR poster.',
                          style: context.textStyles.bodyMedium?.copyWith(
                            color: t.textMuted,
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: AppSpace.x4),
                          StatusBanner(
                            tone: StatusBannerTone.error,
                            message: _error!,
                          ),
                        ],
                        const SizedBox(height: AppSpace.x5),
                        AppTextField(
                          controller: _emailController,
                          label: 'Work email',
                          hintText: 'you@yourshop.com',
                          prefixIcon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          errorText: _fieldError('email'),
                          validator: (val) {
                            final v = (val ?? '').trim();
                            if (v.isEmpty || !v.contains('@')) {
                              return 'Enter a valid email address.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpace.x4),
                        AppTextField(
                          controller: _passwordController,
                          label: 'Password',
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          errorText: _fieldError('password'),
                          onFieldSubmitted: (_) => _handleLogin(),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                          validator: (val) {
                            if ((val ?? '').isEmpty) {
                              return 'Enter your password.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpace.x6),
                        AppButton(
                          label: _submitting ? 'Signing in...' : 'Sign in',
                          variant: AppButtonVariant.primary,
                          expand: true,
                          loading: _submitting,
                          onPressed: _handleLogin,
                        ),
                        if (kDebugMode) ...[
                          const SizedBox(height: AppSpace.x2),
                          AppButton(
                            label: 'Fill demo credentials',
                            variant: AppButtonVariant.text,
                            compact: true,
                            onPressed: () {
                              _emailController.text = 'owner@classiccuts.test';
                              _passwordController.text = 'password';
                            },
                          ),
                        ],
                        const SizedBox(height: AppSpace.x3),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpace.x1,
                          children: [
                            Text(
                              'Need a shop account?',
                              style: context.textStyles.bodySmall,
                            ),
                            AppButton(
                              label: 'Create a shop',
                              variant: AppButtonVariant.text,
                              compact: true,
                              onPressed: () => context.go('/staff/register'),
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
        ),
      ),
    );
  }
}
