import 'package:flutter/material.dart';
import 'package:orient_core/backend.dart';
import 'package:orient_design_system/orient_design_system.dart';

import 'experience_art.dart';

enum AuthView { login, signup, recovery }

/// Presentation only. A null gateway is an explicitly disconnected preview.
class PremiumAuthPage extends StatefulWidget {
  const PremiumAuthPage({
    super.key,
    required this.onBack,
    this.gateway,
    this.label = 'Synthetic demonstration - not connected',
    this.initialView = AuthView.login,
  });
  final VoidCallback onBack;
  final AuthGateway? gateway;
  final String label;
  final AuthView initialView;
  @override
  State<PremiumAuthPage> createState() => _PremiumAuthPageState();
}

class _PremiumAuthPageState extends State<PremiumAuthPage> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final name = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  late AuthView view = widget.initialView;
  bool busy = false, hidden = true, confirmHidden = true, accepted = false;
  String? message;
  bool recoveryRequested = false;

  @override
  void dispose() {
    for (final field in [email, name, password, confirm]) {
      field.dispose();
    }
    super.dispose();
  }

  void change(AuthView next) {
    if (busy) return;
    setState(() {
      form.currentState?.reset();
      password.clear();
      confirm.clear();
      message = null;
      recoveryRequested = false;
      accepted = false;
      hidden = true;
      confirmHidden = true;
      view = next;
    });
  }

  Future<void> submit() async {
    if (busy || !(form.currentState?.validate() ?? false)) return;
    if (view == AuthView.signup && !accepted) {
      setState(() => message = 'Acknowledge the preview privacy notice first.');
      return;
    }
    // Public registration remains disabled until canonical provisioning is
    // verified. Never create or link accounts based on an email address alone.
    if (view == AuthView.signup || widget.gateway == null) {
      setState(
        () => message = view == AuthView.signup
            ? 'Registration is not enabled. No account was created.'
            : 'This is a disconnected preview. No authentication request was sent.',
      );
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (view == AuthView.recovery) {
        await widget.gateway!.requestPasswordReset(email.text.trim());
        if (mounted) {
          setState(() {
            recoveryRequested = true;
            message = 'If the account exists, check your email for reset instructions.';
          });
        }
      } else {
        final result = await widget.gateway!.signIn(
          email.text.trim(),
          password.text,
        );
        if (mounted && result == null)
          setState(
            () => message =
                'Session unavailable. Verify your account and try again.',
          );
        // The existing auth stream owns workspace access. No client role selection.
      }
    } catch (_) {
      if (mounted)
        setState(
          () => message = view == AuthView.recovery
              ? 'Reset request unavailable. Try again later.'
              : 'Sign-in unsuccessful. Check your credentials or connection.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? validateEmail(String? value) =>
      value == null || !RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(value.trim())
      ? 'Enter a valid email'
      : null;

  void privacy() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Preview privacy notice'),
      content: const Text(
        'Use fictional information only in the demo. Do not enter patient records, payment information or real passwords. Production terms and privacy policies require approval before account registration.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final title = switch (view) {
      AuthView.login => 'Welcome back',
      AuthView.signup => 'Create an account',
      AuthView.recovery => 'Forgot password?',
    };
    final action = switch (view) {
      AuthView.login => 'Sign in',
      AuthView.signup => 'Validate registration',
      AuthView.recovery => 'Send reset link',
    };
    final formContent = recoveryRequested
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const OrientBrand(),
              const SizedBox(height: 24),
              Icon(
                Icons.mark_email_read_outlined,
                size: 56,
                color: scheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Check your email',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  message ?? 'If the account exists, check your email for reset instructions.',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Follow the provider email instructions. This screen does not verify recovery or grant access. If the link is invalid or expired, restart recovery.',
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: busy ? null : () => change(AuthView.login),
                child: const Text('Back to sign in'),
              ),
              TextButton(
                onPressed: busy ? null : () => change(AuthView.recovery),
                child: const Text('Restart recovery'),
              ),
            ],
          )
        : AutofillGroup(
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const OrientBrand(),
                  const SizedBox(height: 28),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(switch (view) {
                    AuthView.login =>
                      'Access your authorized pharmacy workspace.',
                    AuthView.signup => 'Preview customer registration. Staff accounts require authorized provisioning.',
                    AuthView.recovery =>
                      'Enter your email to request secure reset instructions.',
                  }),
                  const SizedBox(height: 14),
                  Text(
                    widget.label,
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (view == AuthView.signup) ...[
                    TextFormField(
                      controller: name,
                      enabled: !busy,
                      decoration: const InputDecoration(
                        labelText: 'Full name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) => (v?.trim().length ?? 0) < 2
                          ? 'Enter your name'
                          : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: email,
                    enabled: !busy,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints:
                        widget.gateway == null || view == AuthView.signup
                        ? null
                        : const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: validateEmail,
                  ),
                  if (view != AuthView.recovery) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: password,
                      enabled: !busy,
                      obscureText: hidden,
                      autofillHints:
                          widget.gateway != null && view == AuthView.login
                          ? const [AutofillHints.password]
                          : null,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: hidden ? 'Show password' : 'Hide password',
                          onPressed: busy
                              ? null
                              : () => setState(() => hidden = !hidden),
                          icon: Icon(
                            hidden
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Password required';
                        if (view == AuthView.signup && v.length < 12)
                          return 'Use at least 12 characters';
                        return null;
                      },
                    ),
                  ],
                  if (view == AuthView.login)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: busy
                            ? null
                            : () => change(AuthView.recovery),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                  if (view == AuthView.signup) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: confirm,
                      enabled: !busy,
                      obscureText: confirmHidden,
                      decoration: InputDecoration(
                        labelText: 'Confirm password',
                        suffixIcon: IconButton(
                          tooltip: confirmHidden
                              ? 'Show confirmation'
                              : 'Hide confirmation',
                          onPressed: busy
                              ? null
                              : () => setState(
                                  () => confirmHidden = !confirmHidden,
                                ),
                          icon: Icon(
                            confirmHidden
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty || v != password.text
                          ? 'Passwords must match'
                          : null,
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: accepted,
                      onChanged: busy
                          ? null
                          : (v) => setState(() => accepted = v ?? false),
                      title: const Text(
                        'I understand this is a registration preview',
                      ),
                    ),
                  ],
                  if (message != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message!,
                        style: TextStyle(color: scheme.onSurface),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(action),
                  ),
                  if (view != AuthView.recovery) ...[
                    const SizedBox(height: 12),
                    const OutlinedButton(
                      onPressed: null,
                      child: Text('Continue with Google'),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Google sign-in is not yet configured or authorized.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => change(
                            view == AuthView.login
                                ? AuthView.signup
                                : AuthView.login,
                          ),
                    child: Text(
                      view == AuthView.login
                          ? 'Create an account'
                          : 'Return to login',
                    ),
                  ),
                  TextButton(
                    onPressed: privacy,
                    child: const Text('Privacy and terms preview'),
                  ),
                ],
              ),
            ),
          );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: busy ? null : widget.onBack,
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Orient Plus Pharmacy'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 860;
            final formPanel = Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: formContent,
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsets.all(wide ? 32 : 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 52,
                              child: _AuthVisual(
                                scene: view == AuthView.recovery
                                    ? CareScene.account
                                    : CareScene.pharmacy,
                              ),
                            ),
                            const SizedBox(width: 40),
                            Expanded(flex: 48, child: formPanel),
                          ],
                        )
                      : Column(
                          children: [
                            if (constraints.maxHeight > 650) ...[
                              const SizedBox(
                                width: 168,
                                child: CareArt(scene: CareScene.pharmacy),
                              ),
                              const SizedBox(height: 16),
                            ],
                            formPanel,
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AuthVisual extends StatelessWidget {
  const _AuthVisual({required this.scene});
  final CareScene scene;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: OrientColors.navy,
      borderRadius: BorderRadius.circular(28),
    ),
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Healthcare, closer to you.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'One trusted place for your pharmacy needs.',
            style: TextStyle(color: Color(0xFFD7EAE5), fontSize: 17),
          ),
          const SizedBox(height: 24),
          CareArt(scene: scene),
        ],
      ),
    ),
  );
}
