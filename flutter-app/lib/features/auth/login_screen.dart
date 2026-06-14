import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_state.dart';
import '../../core/theme/app_theme.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email    = TextEditingController();
  final _password = TextEditingController();
  final _formKey  = GlobalKey<FormState>();
  bool  _loading  = false;
  bool  _obscure  = true;
  String? _error;

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    await ref.read(authStateProvider.notifier).signIn(_email.text.trim(), _password.text);
    if (!mounted) return;
    final state = ref.read(authStateProvider);
    if (state.hasError) {
      setState(() { _error = state.error.toString(); _loading = false; });
    } else if (state.value != null) {
      context.go('/home');
    }
  }

  @override
  void dispose() { _email.dispose(); _password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(18)),
                  child: const Icon(Icons.museum_rounded, color: Colors.white, size: 34),
                ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
                const SizedBox(height: 24),
                Text('Welcome back', style: Theme.of(context).textTheme.displayMedium)
                  .animate().fadeIn(delay: 200.ms),
                Text('Sign in to continue your museum experience',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey))
                  .animate().fadeIn(delay: 300.ms),
                const SizedBox(height: 36),

                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color:        Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border:       Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                  ),
                  const SizedBox(height: 16),
                ],

                TextFormField(
                  controller:  _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration:  const InputDecoration(
                    labelText:    'Email',
                    prefixIcon:   Icon(Icons.email_outlined),
                  ),
                  validator: (v) => (v?.contains('@') ?? false) ? null : 'Enter a valid email',
                ).animate().fadeIn(delay: 400.ms),
                const SizedBox(height: 16),

                TextFormField(
                  controller:   _password,
                  obscureText:  _obscure,
                  decoration:   InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => (v?.length ?? 0) >= 8 ? null : 'Minimum 8 characters',
                ).animate().fadeIn(delay: 450.ms),
                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : _signIn,
                    child: _loading
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Sign In'),
                  ),
                ).animate().fadeIn(delay: 500.ms),

                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () {},
                    child: const Text('Continue as Guest →'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
