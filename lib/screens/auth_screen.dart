import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool register = false, obscure = true, remember = true;
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final state = context.read<AppState>();
    bool ok;
    if (register)
      ok = await state.register(
        name.text,
        email.text,
        phone.text,
        password.text,
      );
    else
      ok = await state.login(email.text, password.text, remember);
    if (!ok && mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error ?? 'Operation failed')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width > 700;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Card(
              elevation: 12,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: SizedBox(
                height: 620,
                child: Row(
                  children: [
                    if (wide)
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(40),
                          decoration: const BoxDecoration(
                            color: Color(0xFF123B70),
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(24),
                              bottomLeft: Radius.circular(24),
                            ),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.apartment_rounded,
                                color: Colors.white,
                                size: 64,
                              ),
                              SizedBox(height: 24),
                              Text(
                                'BARIGA AFRICA HOTEL',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Professional hotel operations and guest management.',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Form(
                          key: form,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                register ? 'Create account' : 'Welcome back',
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF123B70),
                                ),
                              ),
                              const SizedBox(height: 24),
                              if (register) ...[
                                _field(name, 'Full name', Icons.person_outline),
                                const SizedBox(height: 12),
                                _field(
                                  phone,
                                  'Phone number',
                                  Icons.phone_outlined,
                                  keyboard: TextInputType.phone,
                                ),
                                const SizedBox(height: 12),
                              ],
                              _field(
                                email,
                                'Email address',
                                Icons.email_outlined,
                                keyboard: TextInputType.emailAddress,
                              ),
                              const SizedBox(height: 12),
                              _field(
                                password,
                                'Password',
                                Icons.lock_outline,
                                password: true,
                              ),
                              if (register) ...[
                                const SizedBox(height: 12),
                                _field(
                                  confirm,
                                  'Confirm password',
                                  Icons.lock_reset,
                                  password: true,
                                ),
                              ],
                              if (!register)
                                CheckboxListTile(
                                  value: remember,
                                  contentPadding: EdgeInsets.zero,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  title: const Text('Remember me'),
                                  onChanged: (v) =>
                                      setState(() => remember = v ?? false),
                                ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: FilledButton(
                                  onPressed: context.watch<AppState>().loading
                                      ? null
                                      : submit,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF2563EB),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: context.watch<AppState>().loading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(
                                          register
                                              ? 'Create account'
                                              : 'Sign in',
                                        ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => setState(() {
                                  register = !register;
                                  form.currentState?.reset();
                                }),
                                child: Text(
                                  register
                                      ? 'Already have an account? Sign in'
                                      : 'New here? Create account',
                                ),
                              ),
                            ],
                          ),
                        ),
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

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    bool password = false,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboard,
    obscureText: password && obscure,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: password
          ? IconButton(
              icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => obscure = !obscure),
            )
          : null,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
    validator: (v) {
      if (v == null || v.trim().isEmpty) return '$label is required';
      if (label.contains('Email') && !v.contains('@'))
        return 'Enter a valid email';
      if (password && v.length < 6) return 'Minimum 6 characters';
      if (label == 'Confirm password' && v != passwordControllerText())
        return 'Passwords do not match';
      return null;
    },
  );
  String passwordControllerText() => password.text;
}
