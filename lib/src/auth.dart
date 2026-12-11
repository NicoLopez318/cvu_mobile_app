import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'model.dart';
import 'portal.dart';
import 'style.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, this.state});
  final AppState? state;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(),
      username = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController(),
      student = TextEditingController(),
      code = TextEditingController();
  late final AppState _state;
  bool signup = false,
      hidden = true,
      remember = false,
      sent = false,
      activeRecord = true;
  int stage = 0;
  bool busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _state = widget.state ?? AppState();
  }
  @override
  void dispose() {
    for (final c in [email, username, password, confirm, student, code]) {
      c.dispose();
    }
    super.dispose();
  }

  String? validate(String label, String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '$label is required';
    if (label == 'Email' &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
      return 'Enter a valid email address';
    }
    if (label == 'Password' && text.length < 6) {
      return 'Use at least 6 characters';
    }
    if (label == 'Confirm password' && value != password.text) {
      return 'Passwords do not match';
    }
    if (label == 'Verification Code' && text != '8888') {
      return 'Invalid verification code';
    }
    if (label == 'Student ID' && !RegExp(r'^\d{4}-?\d{4,}$').hasMatch(text)) {
      return 'Use a student ID such as 2023-2636';
    }
    return null;
  }

  Widget input(
    String label,
    TextEditingController controller, {
    bool secret = false,
    bool small = false,
  }) => TextFormField(
    controller: controller,
    obscureText: secret && hidden,
    style: TextStyle(fontFamily: 'Roboto', fontSize: small ? 12 : 14),
    keyboardType: label == 'Email'
        ? TextInputType.emailAddress
        : label == 'Verification Code'
        ? TextInputType.number
        : TextInputType.text,
    decoration: InputDecoration(
      isDense: true,
      filled: false,
      hintText: label == 'Student ID'
          ? '2023 - 2020'
          : label == 'Verification Code'
          ? '8888'
          : label == 'Confirm password'
          ? 'Enter your password'
          : 'Enter your ${label.toLowerCase()}',
      hintStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: small ? 12 : 14,
        color: const Color(0xFFB8C5E6),
      ),
      contentPadding: EdgeInsets.symmetric(
        horizontal: small ? 12 : 20,
        vertical: small ? 9 : 13.5,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.white),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.white, width: 1.5),
      ),
      suffixIconConstraints: const BoxConstraints(minHeight: 40, minWidth: 40),
      suffixIcon: secret
          ? IconButton(
              onPressed: () => setState(() => hidden = !hidden),
              icon: Icon(
                hidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: const Color(0xFFB8C5E6),
              ),
            )
          : null,
    ),
    validator: (v) => validate(label, v),
  );
  Widget field(
    String label,
    TextEditingController controller, {
    bool secret = false,
    double bottom = 20,
  }) => Padding(
    padding: EdgeInsets.only(bottom: bottom),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(TextSpan(children: [
          TextSpan(text: label, style: const TextStyle(fontFamily: 'Roboto', fontSize: 16)),
          TextSpan(text: ' *', style: const TextStyle(fontFamily: 'Roboto', fontSize: 16, color: Colors.red)),
        ])),
        const SizedBox(height: 5),
        input(label, controller, secret: secret),
      ],
    ),
  );
  Widget action(
    String text,
    VoidCallback onTap, {
    double? width,
    double height = 47,
  }) => SizedBox(
    width: width ?? double.infinity,
    child: FilledButton(
      onPressed: busy ? null : onTap,
      style: FilledButton.styleFrom(
        backgroundColor: orange,
        foregroundColor: Colors.white,
        minimumSize: Size(0, height),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        textStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: height <= 33 ? 11 : 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      ),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );

  Future<void> _submit() async {
    if (!form.currentState!.validate()) return;

    setState(() {
      busy = true;
      _error = null;
    });

    if (signup) {
      final result = await api.register(
        email: email.text.trim(),
        username: username.text.trim(),
        password: password.text,
      );

      if (!mounted) return;
      setState(() => busy = false);

      if (result.signedIn || result.challengeRequired) {
        if (result.challengeRequired) {
          await _verifyChallenge();
        } else {
          await _state.load();
          if (!mounted) return;
          if (result.emailVerified) {
            _openApp();
          } else {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => EmailVerifyScreen(state: _state)),
            );
          }
        }
        return;
      }

      if (result.status == AuthStatus.failure) {
        final loginResult = await api.login(
          login: email.text.trim(),
          password: password.text,
        );
        if (!mounted) return;
        setState(() => busy = false);
        if (loginResult.signedIn || loginResult.challengeRequired) {
          if (loginResult.challengeRequired) {
            await _verifyChallenge();
          } else if (loginResult.emailVerified) {
            _openApp();
          } else {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => EmailVerifyScreen(state: _state)),
            );
          }
          return;
        }
      }

      setState(() {
        _error = result.error ?? 'Unable to create account. Please try again.';
      });
      return;
    }

    final result = await api.login(
      login: email.text.trim(),
      password: password.text,
      remember: remember,
    );

    if (!mounted) return;

    if (result.challengeRequired) {
      setState(() => busy = false);
      await _verifyChallenge();
      return;
    }

    if (result.signedIn) {
      if (!mounted) return;
      await _state.load();
      if (!mounted) return;
      if (result.emailVerified) {
        _openApp();
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => EmailVerifyScreen(state: _state)),
        );
      }
      return;
    }

    setState(() {
      busy = false;
      _error = result.error ?? 'Unable to sign in. Please try again.';
    });
  }

  void _openApp() {
    final s = _state;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => Portal(studentId: s.profile?.studentId ?? '', state: s),
      ),
    );
  }

  Future<void> _verifyChallenge() async {
    final code = TextEditingController();
    final form = GlobalKey<FormState>();
    String? dialogError;
    bool sending = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Two-factor authentication'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Enter the 6-digit sign-in code sent to your email.',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: code,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(labelText: 'Code *'),
                  validator: (value) {
                    if ((value ?? '').trim().length != 6) {
                      return 'Enter the 6-digit code';
                    }
                    return null;
                  },
                ),
                if (dialogError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      dialogError!,
                      style: const TextStyle(color: Color(0xFFFF6A6A)),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: sending ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: sending
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      setDialogState(() {
                        sending = true;
                        dialogError = null;
                      });
                      final result = await api.challenge(code.text.trim());
                      if (!dialogContext.mounted) return;
                      if (result.signedIn) {
                        Navigator.pop(dialogContext);
                        setState(() => busy = false);
                        await _state.load();
                        if (!mounted) return;
                        if (result.emailVerified) {
                          _openApp();
                        } else {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(builder: (_) => EmailVerifyScreen(state: _state)),
                          );
                        }
                      } else {
                        setDialogState(() {
                          sending = false;
                          dialogError =
                              result.error ?? 'Incorrect or expired code.';
                        });
                      }
                    },
              child: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Verify'),
            ),
          ],
        ),
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 300));
    code.dispose();
  }

  Future<void> _forgotPassword() async {
    final emailCtrl = TextEditingController(text: email.text);
    final formKey = GlobalKey<FormState>();
    String? dialogError;
    bool sending = false;
    bool sent = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Forgot password'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!sent) ...[
                  const Text(
                    'A reset link will be sent to your email address.',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'Email *'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Email is required';
                      if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim())) return 'Enter a valid email';
                      return null;
                    },
                  ),
                ] else ...[
                  const Text(
                    'If an account exists for this email, a password reset link has been sent.',
                    textAlign: TextAlign.center,
                  ),
                ],
                if (dialogError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      dialogError!,
                      style: const TextStyle(color: Color(0xFFFF6A6A)),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            if (!sent)
              TextButton(
                onPressed: sending ? null : () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
            if (sent)
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Done'),
              ),
            if (!sent)
              FilledButton(
                onPressed: sending
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() {
                          sending = true;
                          dialogError = null;
                        });
                        final result = await api.forgotPassword(
                          email: emailCtrl.text.trim(),
                        );
                        if (!dialogContext.mounted) return;
                        setDialogState(() => sending = false);
                        if (result.ok) {
                          setDialogState(() => sent = true);
                        } else {
                          setDialogState(() {
                            dialogError = result.error ?? 'Unable to send reset link.';
                          });
                        }
                      },
                child: sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send'),
              ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    emailCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: cvuTheme.copyWith(
      textTheme: cvuTheme.textTheme.apply(fontFamily: 'Roboto'),
    ),
    child: Scaffold(
      backgroundColor: const Color(0xFF223E94),
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _AuthWave())),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 412),
                      child: stage == 0
                          ? credentials()
                          : verification(constraints.maxHeight),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget credentials() => Padding(
    padding: const EdgeInsets.fromLTRB(36, 76, 36, 28),
    child: Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'i',
                  style: TextStyle(color: Color(0xFF091837)),
                ),
                TextSpan(text: 'Serve'),
              ],
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 42,
              height: 1.2,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.7,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            signup ? 'Lead. Connect. Achieve.' : 'Level Up Your Campus Journey',
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: 'Roboto', fontSize: 15),
          ),
          const SizedBox(height: 7),
          const Text(
            'Designed to simplify student participation,\ncommunication, and campus engagement.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Roboto',
              color: Color(0xFFB8C5E6),
              fontSize: 13,
              height: 2.25,
            ),
          ),
          SizedBox(height: signup ? 37 : 105),
          Text(
            signup ? 'Create your\nAccount' : 'Welcome\nBack',
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 32,
              fontWeight: FontWeight.w700,
              height: 1.12,
              letterSpacing: -1.5,
            ),
          ),
          SizedBox(height: signup ? 14 : 27),
          field('Email', email),
          if (signup) field('Username', username),
          field('Password', password, secret: true, bottom: signup ? 20 : 0),
          if (signup)
            field('Confirm password', confirm, secret: true, bottom: 14),
          if (!signup) ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 16,
                      child: Checkbox(
                        value: remember,
                        onChanged: (v) => setState(() => remember = v!),
                        side: const BorderSide(color: Colors.white),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(3),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text('Remember me', style: TextStyle(fontSize: 12)),
                  ],
                ),
                TextButton(
                  onPressed: busy ? null : _forgotPassword,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Forgot Password',
                    style: TextStyle(fontSize: 12, fontFamily: 'Roboto'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: Color(0xFFFF6A6A),
                  fontSize: 12,
                  fontFamily: 'Roboto',
                ),
                textAlign: TextAlign.center,
              ),
            ),
          action(signup ? 'Create Account' : 'Log in', () async { await _submit(); }),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Or',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14),
            ),
          ),
          OutlinedButton.icon(
            onPressed: busy ? null : () => notice(
              context,
              'Google sign-in requires account services. Use the email form for this preview.',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white),
              minimumSize: const Size(0, 47),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: Image.asset('assets/ui/google.png', width: 20, height: 20),
            label: const Text(
              'Sign in with Google',
              style: TextStyle(
                fontSize: 14,
                fontFamily: 'Roboto',
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                signup ? 'Already have an Account?' : 'Don’t have an Account?',
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  signup = !signup;
                  form.currentState?.reset();
                }),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: EdgeInsets.zero,
                ),
                child: Text(
                  signup ? 'Login' : 'Sign up',
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    color: orange,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget verification(double viewportHeight) => Padding(
    padding: EdgeInsets.fromLTRB(31, 32, 31, stage == 1 ? 42 : 76),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (stage == 1)
          const Text(
            'Verify Student Account',
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -.7,
            ),
          ),
        Container(
          constraints: const BoxConstraints(minHeight: 275),
          padding: EdgeInsets.symmetric(
            horizontal: stage == 1 ? 40 : 16,
            vertical: 18,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF3751A1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: stage == 1
              ? Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(TextSpan(children: [
                        TextSpan(text: 'Student ID', style: TextStyle(fontSize: 11)),
                        TextSpan(text: ' *', style: TextStyle(fontSize: 11, color: Colors.red)),
                      ])),
                      const SizedBox(height: 5),
                      input('Student ID', student, small: true),
                      const SizedBox(height: 22),
                      Text.rich(TextSpan(children: [
                        TextSpan(text: 'Verification Code', style: TextStyle(fontSize: 11)),
                        TextSpan(text: ' *', style: TextStyle(fontSize: 11, color: Colors.red)),
                      ])),
                      const SizedBox(height: 7),
                      LayoutBuilder(
                        builder: (_, c) {
                          final sendButton = FilledButton(
                            onPressed: () {
                              if (validate('Student ID', student.text) !=
                                  null) {
                                notice(context, 'Enter your student ID first.');
                                return;
                              }
                              setState(() => sent = true);
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: orange,
                              minimumSize: const Size(0, 33),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            child: const Text(
                              'Send Verification Code',
                              textAlign: TextAlign.center,
                            ),
                          );
                          return c.maxWidth < 230 ||
                                  MediaQuery.textScalerOf(context).scale(12) >
                                      14
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    input(
                                      'Verification Code',
                                      code,
                                      small: true,
                                    ),
                                    const SizedBox(height: 6),
                                    sendButton,
                                  ],
                                )
                              : Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 43,
                                      child: input(
                                        'Verification Code',
                                        code,
                                        small: true,
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    Expanded(flex: 57, child: sendButton),
                                  ],
                                );
                        },
                      ),
                      const SizedBox(height: 20),
                      const SizedBox(height: 43),
                      Center(
                        child: action(
                          'Verify',
                          () async {
                            if (!sent) {
                              notice(
                                context,
                                'Request a verification code first.',
                              );
                              return;
                            }
                            if (form.currentState!.validate()) {
                              setState(() => busy = true);
                              final result = await api.confirmStudent(
                                studentId: student.text.trim(),
                              );
                              if (!mounted) return;
                              setState(() => busy = false);
                              if (result.signedIn || result.ok) {
                                setState(() {
                                  activeRecord = true;
                                  stage = 2;
                                });
                                await _state.reload();
                              } else {
                                setState(() {
                                  activeRecord = false;
                                  stage = 2;
                                });
                              }
                            }
                          },
                          width: 98,
                          height: 33,
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      stage == 2
                          ? Icons.check_circle_outline
                          : Icons.error_outline,
                      size: stage == 2
                          ? 78
                          : activeRecord
                          ? 92
                          : 82,
                      color: stage == 2
                          ? const Color(0xFF12E000)
                          : activeRecord
                          ? const Color(0xFFFF0000)
                          : const Color(0xFFA3AFDC),
                    ),
                    SizedBox(height: stage == 2 ? 26 : 16),
                    Text(
                      stage == 2
                          ? 'Your student account has been\nsuccessfully linked.'
                          : activeRecord
                          ? 'Active Record Found'
                          : 'No Record Found',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: stage == 2
                            ? 15
                            : activeRecord
                            ? 24
                            : 32,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                        letterSpacing: -.8,
                      ),
                    ),
                    if (stage == 3 && !activeRecord)
                      const Text(
                        'Proceed to the CVU Office for more concerns',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: 'Roboto', fontSize: 11),
                      ),
                    SizedBox(height: stage == 2 ? 50 : 34),
                    action(
                      stage == 2
                          ? 'Next'
                          : activeRecord
                          ? 'Go to Dashboard'
                          : 'Back to Homepage',
                      () {
                        if (stage == 2) {
                          setState(() => stage = 3);
                        } else if (!activeRecord) {
                          setState(() {
                            stage = 0;
                            sent = false;
                            code.clear();
                          });
                        } else {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  Portal(studentId: student.text.trim(), state: _state),
                            ),
                          );
                        }
                      },
                      width: stage == 3 && activeRecord ? 194 : 132,
                      height: 32,
                    ),
                  ],
                ),
        ),
        if (stage == 1)
          TextButton(
            onPressed: () => setState(() => stage = 0),
            child: const Text(
              'Back to login',
              style: TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
      ],
    ),
  );
}

class _AuthWave extends CustomPainter {
  const _AuthWave();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 412, size.height / 917);
    final path = Path()
      ..moveTo(0, 114)
      ..cubicTo(116, 132, 250, 191, 200, 335)
      ..cubicTo(159, 438, 78, 555, 94, 685)
      ..cubicTo(100, 799, 217, 823, 412, 799)
      ..lineTo(412, 917)
      ..lineTo(0, 917)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF173287));
  }

  @override
  bool shouldRepaint(covariant _AuthWave oldDelegate) => false;
}

class EmailVerifyScreen extends StatefulWidget {
  const EmailVerifyScreen({super.key, required this.state});
  final AppState state;
  @override
  State<EmailVerifyScreen> createState() => _EmailVerifyScreenState();
}

class _EmailVerifyScreenState extends State<EmailVerifyScreen> {
  bool busy = false;
  String? _message;
  String? _error;

  Future<void> _resend() async {
    setState(() {
      busy = true;
      _error = null;
    });
    final result = await api.resendVerification();
    if (!mounted) return;
    setState(() => busy = false);
    if (result.ok) {
      setState(() => _message = 'Verification email sent. Please check your inbox.');
    } else {
      setState(() => _error = result.error ?? 'Unable to resend verification email.');
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: cvuTheme.copyWith(
      textTheme: cvuTheme.textTheme.apply(fontFamily: 'Roboto'),
    ),
    child: Scaffold(
      backgroundColor: const Color(0xFF223E94),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 412),
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.mark_email_unread_outlined,
                          size: 80,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Verify your email',
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'A verification link has been sent to your email address. '
                          'Please open the link to activate your account, then return here to sign in.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 14,
                            color: Color(0xFFB8C5E6),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (_message != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1300FF).withValues(alpha: .15),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFF1300FF).withValues(alpha: .4)),
                              ),
                              child: Text(
                                _message!,
                                style: const TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 13,
                                  color: Color(0xFF8A9BFF),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 12,
                                color: Color(0xFFFF6A6A),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        action('Resend Verification Email', _resend, busy: busy),
                        const SizedBox(height: 12),
                        const Text(
                          'Or',
                          style: TextStyle(fontSize: 14, color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        action('Back to Login', () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (_) => AuthPage(state: widget.state),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget action(String text, VoidCallback onTap, {bool busy = false}) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: busy ? null : onTap,
      style: FilledButton.styleFrom(
        backgroundColor: orange,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 47),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      ),
      child: busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(text, textAlign: TextAlign.center),
    ),
  );
}
