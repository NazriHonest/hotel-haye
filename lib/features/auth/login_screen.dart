import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final fullName = TextEditingController();
  final email = TextEditingController();
  final username = TextEditingController(text: 'platformadmin');
  final phone = TextEditingController();
  final password = TextEditingController();
  bool registering = false;
  String? error;
  String? message;

  @override
  void dispose() {
    fullName.dispose();
    email.dispose();
    username.dispose();
    phone.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() {
      error = null;
      message = null;
    });
    try {
      if (registering) {
        await ref
            .read(sessionControllerProvider.notifier)
            .register(
              fullName: fullName.text.trim(),
              email: email.text.trim(),
              username: username.text.trim(),
              phone: phone.text.trim(),
              password: password.text,
            );
        setState(() {
          registering = false;
          message = 'Account created. Sign in with your new credentials.';
          password.clear();
        });
      } else {
        await ref
            .read(sessionControllerProvider.notifier)
            .login(
              baseUrl: ref.read(apiClientProvider).baseUrl,
              usernameOrEmail: username.text.trim(),
              password: password.text,
            );
      }
    } on ApiException catch (exception) {
      setState(() => error = exception.message);
    } catch (exception) {
      setState(() => error = exception.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionControllerProvider);
    return Scaffold(
      appBar: widget.onBack == null
          ? null
          : AppBar(
              leading: IconButton(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Back',
              ),
              title: const Text('Admin Login'),
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 18 : 24),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.hotel_class_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Hotel Haye',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 24),
                    if (registering) ...[
                      TextFormField(
                        controller: fullName,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: required,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: email,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: required,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: username,
                      decoration: const InputDecoration(
                        labelText: 'Username or Email',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: registering ? null : required,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: password,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      obscureText: true,
                      validator: required,
                      onFieldSubmitted: (_) => submit(),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    if (message != null) ...[
                      const SizedBox(height: 12),
                      Text(message!),
                    ],
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: session.isBusy ? null : submit,
                      icon: session.isBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.login),
                      label: Text(registering ? 'Create Account' : 'Sign In'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: session.isBusy
                          ? null
                          : () => setState(() {
                              registering = !registering;
                              error = null;
                              message = null;
                              username.text = registering
                                  ? ''
                                  : username.text.trim().isEmpty
                                  ? 'platformadmin'
                                  : username.text;
                            }),
                      child: Text(
                        registering
                            ? 'Already have an account? Sign in'
                            : 'Create a new account',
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

  String? required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;
}
