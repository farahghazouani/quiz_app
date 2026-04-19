import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  String _role   = 'participant';
  bool _loading  = false;
  bool _obscure  = true;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    final err = await context.read<AuthService>().register(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
      role: _role,
    );
    if (mounted) setState(() { _loading = false; _error = err; });
  }

  Widget _roleCard(String role, IconData icon, String label, Color color) {
    final selected = _role == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : Colors.grey.shade300,
              width: 2)),
          child: Column(children: [
            Icon(icon, color: selected ? Colors.white : AppColors.textMuted,
              size: 30),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(
              color: selected ? Colors.white : AppColors.textDark,
              fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: AppColors.textDark),
          onPressed: () => Navigator.pop(context)),
        title: const Text('Créer un compte',
          style: TextStyle(color: AppColors.textDark,
            fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tu es ?',
                  style: TextStyle(fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark)),
                const SizedBox(height: 12),
                Row(children: [
                  _roleCard('presenter',
                    Icons.present_to_all_rounded,
                    'Présentateur', AppColors.primary),
                  const SizedBox(width: 12),
                  _roleCard('participant',
                    Icons.person_rounded,
                    'Participant', AppColors.secondary),
                ]),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    Icon(
                      _role == 'presenter'
                        ? Icons.info_outline
                        : Icons.person_outline,
                      color: AppColors.primary, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(
                      _role == 'presenter'
                        ? 'Tu pourras créer et animer des quiz en direct.'
                        : 'Tu pourras rejoindre des sessions et jouer.',
                      style: const TextStyle(
                        color: AppColors.primary, fontSize: 12))),
                  ]),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom complet',
                    prefixIcon: Icon(Icons.person_outlined)),
                  validator: (v) =>
                    v!.trim().length >= 2 ? null : 'Min 2 caractères',
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined)),
                  validator: (v) =>
                    v!.contains('@') ? null : 'Email invalide',
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Mot de passe',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                      onPressed: () =>
                        setState(() => _obscure = !_obscure))),
                  validator: (v) =>
                    v!.length >= 6 ? null : 'Min 6 caractères',
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200)),
                    child: Row(children: [
                      const Icon(Icons.error_outline,
                        color: Colors.red, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_error!,
                        style: const TextStyle(
                          color: Colors.red, fontSize: 13))),
                    ])),
                ],
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _register,
                    child: _loading
                      ? const SizedBox(width: 22, height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                      : const Text('Créer mon compte',
                          style: TextStyle(fontSize: 16)))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
