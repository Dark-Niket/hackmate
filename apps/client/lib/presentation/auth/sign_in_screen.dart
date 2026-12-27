import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_motion.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';

/// Material 3 Expressive sign-in & sign-up screen supporting Google Credential
/// Manager, email/password, Demo Workspace, and post-login Lottie celebration.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSignUpMode = false;
  bool _isSubmitting = false;
  bool _showSuccessAnimation = false;
  String? _signedInName;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(color: colorScheme.onErrorContainer),
          ),
          backgroundColor: colorScheme.errorContainer,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _playLoginAnimationAndEnter(UserProfile user) async {
    if (!mounted) return;
    setState(() {
      _showSuccessAnimation = true;
      _signedInName = user.displayName.isNotEmpty ? user.displayName : null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return;
    ref.read(loginAnimationProvider.notifier).setPlaying(false);
    context.go('/');
  }

  Future<void> _submitEmailSignIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    ref.read(loginAnimationProvider.notifier).setPlaying(true);

    try {
      final notifier = ref.read(authUserProvider.notifier);
      if (_isSignUpMode) {
        await notifier.signUpWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          displayName: _nameController.text.trim(),
        );
      } else {
        await notifier.signInWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }
      final signedInUser = ref.read(authUserProvider).valueOrNull;
      if (signedInUser != null && mounted) {
        await _playLoginAnimationAndEnter(signedInUser);
        return;
      }
      ref.read(loginAnimationProvider.notifier).setPlaying(false);
      if (ref.read(authUserProvider).hasError && mounted) {
        _showError(ref.read(authUserProvider).error.toString());
      }
    } catch (error) {
      ref.read(loginAnimationProvider.notifier).setPlaying(false);
      _showError(error.toString());
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _continueWithGoogle() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    ref.read(loginAnimationProvider.notifier).setPlaying(true);

    try {
      await ref.read(authUserProvider.notifier).signInWithGoogle();
      final authState = ref.read(authUserProvider);
      final signedInUser = authState.valueOrNull;
      if (signedInUser != null && mounted) {
        await _playLoginAnimationAndEnter(signedInUser);
        return;
      }
      ref.read(loginAnimationProvider.notifier).setPlaying(false);
      if (authState.hasError && mounted) {
        _showError(authState.error.toString());
        return;
      }
      _showError(
        'Google sign-in was cancelled or did not return an account. '
        'If you did not cancel, check the Google/Supabase OAuth configuration.',
      );
    } catch (error) {
      ref.read(loginAnimationProvider.notifier).setPlaying(false);
      _showError(error.toString());
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _continueWithDemo() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final demoUser = ref.read(authRepositoryProvider).getCurrentUser() ??
          const UserProfile(
            id: 'demo-user',
            displayName: 'Demo Builder',
            email: 'demo@hackmate.dev',
            timezone: 'Asia/Kolkata',
            notificationsEnabled: true,
          );
      ref.read(authUserProvider.notifier).updateProfile(demoUser);
      if (mounted) {
        context.go('/');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: AppMotion.duration(context, AppMotion.expressiveDuration),
          switchInCurve: AppMotion.curve(context, AppMotion.spatialCurve),
          child: _showSuccessAnimation
              ? _LoginSuccessView(
                  key: const ValueKey<String>('login-success'),
                  displayName: _signedInName,
                )
              : Center(
                  key: const ValueKey<String>('login-form'),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Expressive Hero Header
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(AppRadius.xl),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const BrandMark(size: 40),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Text(
                                        'HackMate',
                                        style: theme.textTheme.headlineMedium
                                            ?.copyWith(
                                          color: colorScheme.onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.md,
                                        vertical: AppSpacing.xs,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colorScheme.tertiaryContainer,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.full,
                                        ),
                                      ),
                                      child: Text(
                                        'WORKSPACE',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color:
                                              colorScheme.onTertiaryContainer,
                                          letterSpacing: 0.7,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  _isSignUpMode
                                      ? 'Create your team workspace'
                                      : 'Build together. Submit on time.',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Track milestones, handoffs, and repo proof in one place.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onPrimaryContainer
                                        .withValues(alpha: 0.82),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Google Sign-In Primary Pill
                          FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              backgroundColor: colorScheme.surfaceContainerHigh,
                              foregroundColor: colorScheme.onSurface,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xl,
                                vertical: AppSpacing.lg,
                              ),
                            ),
                            onPressed:
                                _isSubmitting ? null : _continueWithGoogle,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                _GoogleLogo(size: 20),
                                SizedBox(width: AppSpacing.md),
                                Text('Continue with Google'),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Form Container
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(AppRadius.xl),
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      ExpressiveTogglePill(
                                        label: 'Sign in',
                                        selected: !_isSignUpMode,
                                        onTap: () {
                                          if (_isSubmitting) return;
                                          setState(() {
                                            _isSignUpMode = false;
                                            _errorMessage = null;
                                          });
                                        },
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      ExpressiveTogglePill(
                                        label: 'Create account',
                                        selected: _isSignUpMode,
                                        onTap: () {
                                          if (_isSubmitting) return;
                                          setState(() {
                                            _isSignUpMode = true;
                                            _errorMessage = null;
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  if (_errorMessage != null) ...[
                                    Container(
                                      padding:
                                          const EdgeInsets.all(AppSpacing.md),
                                      decoration: BoxDecoration(
                                        color: colorScheme.errorContainer,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.md,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.error_outline,
                                            size: 18,
                                            color: colorScheme.onErrorContainer,
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: Text(
                                              _errorMessage!,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: colorScheme
                                                    .onErrorContainer,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                  ],
                                  if (_isSignUpMode) ...[
                                    TextFormField(
                                      controller: _nameController,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        labelText: 'Your name',
                                        hintText: 'Alex',
                                        prefixIcon:
                                            Icon(Icons.person_outline_rounded),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                  ],
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    autofillHints: const [AutofillHints.email],
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'Email',
                                      hintText: 'you@team.dev',
                                      prefixIcon:
                                          Icon(Icons.mail_outline_rounded),
                                    ),
                                    validator: (value) {
                                      final text = value?.trim() ?? '';
                                      if (text.isEmpty || !text.contains('@')) {
                                        return 'Enter a valid email address.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  TextFormField(
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) =>
                                        _submitEmailSignIn(),
                                    decoration: InputDecoration(
                                      labelText: 'Password',
                                      prefixIcon:
                                          const Icon(Icons.lock_outline_rounded),
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Show password'
                                            : 'Hide password',
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                      ),
                                    ),
                                    validator: (value) {
                                      if ((value ?? '').length < 6) {
                                        return 'Password must be at least 6 characters.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  FilledButton(
                                    onPressed: _isSubmitting
                                        ? null
                                        : _submitEmailSignIn,
                                    child: _isSubmitting
                                        ? SizedBox(
                                            height: 18,
                                            width: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: colorScheme.onPrimary,
                                            ),
                                          )
                                        : Text(
                                            _isSignUpMode
                                                ? 'Create account'
                                                : 'Sign in with email',
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          OutlinedButton.icon(
                            onPressed:
                                _isSubmitting ? null : _continueWithDemo,
                            icon: const Icon(Icons.play_arrow_outlined),
                            label: const Text('Continue with Demo Workspace'),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          TextButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => context.go('/onboarding'),
                            child: const Text(
                              'Configure timezone & notifications',
                            ),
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

class _LoginSuccessView extends StatelessWidget {
  const _LoginSuccessView({
    super.key,
    this.displayName,
  });

  final String? displayName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Lottie.asset(
              'assets/animations/login_animation.json',
              width: 180,
              height: 180,
              repeat: false,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              displayName != null
                  ? 'Welcome, $displayName!'
                  : 'Signed in!',
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Opening your HackMate workspace...',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Crisp vector-drawn official 4-color Google "G" mark.
class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo({this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2);
    final double strokeWidth = w * 0.20;
    final Rect arcRect = Rect.fromCircle(
      center: center,
      radius: (w - strokeWidth) / 2,
    );

    const double deg = 3.1415926535897932 / 180.0;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Red (top)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(arcRect, -145 * deg, 105 * deg, false, paint);

    // Yellow (left)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(arcRect, 145 * deg, 70 * deg, false, paint);

    // Green (bottom)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(arcRect, 40 * deg, 105 * deg, false, paint);

    // Blue (right arc)
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(arcRect, -5 * deg, 45 * deg, false, paint);

    // Blue horizontal crossbar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        w * 0.50,
        h * 0.50 - strokeWidth / 2,
        w * 0.48,
        strokeWidth,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
