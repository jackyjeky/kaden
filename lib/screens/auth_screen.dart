import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/voltrun_logo.dart';
import 'main_shell.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = false;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final state = VoltRunScope.of(context);
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.length < 4) {
      setState(() => _error = 'Enter a valid email and password (4+ chars).');
      return;
    }
    if (_isRegister && _nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Enter your athlete name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    if (_isRegister) {
      await state.registerAccount(
        name: _nameCtrl.text.trim(),
        email: email,
        password: pass,
      );
      if (!mounted) return;
      _goHome();
    } else {
      final ok = await state.loginAccount(email: email, password: pass);
      if (!mounted) return;
      if (ok) {
        _goHome();
      } else {
        setState(() {
          _busy = false;
          _error = 'No matching local account found. Try registering or demo mode.';
        });
      }
    }
  }

  void _goHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 28),
              const Center(child: VoltRunLogo(size: 72)),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'VOLTRUN',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.2,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'Every split. Every climb. Pro analytics unlocked.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.textSecondary, fontSize: 13.5),
                ),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.elevated,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    _modeBtn('Sign In', !_isRegister,
                        () => setState(() => _isRegister = false)),
                    _modeBtn('Create Account', _isRegister,
                        () => setState(() => _isRegister = true)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (_isRegister) ...[
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.coral, fontSize: 12.5),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _busy ? null : _submit,
                child: Text(_isRegister ? 'Create Local Profile' : 'Sign In'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  await VoltRunScope.of(context).signInDemo();
                  if (mounted) _goHome();
                },
                icon: const Icon(Icons.bolt_rounded, color: AppColors.volt),
                label: const Text('Continue as Demo Pro Athlete'),
              ),
              const SizedBox(height: 18),
              Text(
                '100% offline-first local SQLite storage. Your data stays on your device.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: p.textTertiary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeBtn(String label, bool active, VoidCallback onTap) {
    final p = VoltPalette.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accentFill : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: active ? p.onAccentFill : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
