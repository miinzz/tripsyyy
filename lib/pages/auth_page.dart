import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show supabase;
import '../theme.dart';
import '../widgets/tripsy_logo.dart';

enum AuthMode { signIn, signUp }

/// Rute `/auth` - halaman Masuk / Daftar memakai Supabase Auth (email +
/// password).
///
/// Argumen rute (opsional, berupa Map):
///   * `mode: 'signup'`  buka langsung di tab Daftar
///   * `redirect: '/itinerary'`  tujuan setelah berhasil masuk (default `/`)
///
/// Bila "Confirm email" aktif di Dashboard Supabase, pendaftaran tidak
/// langsung login. Halaman akan meminta pengguna mengecek email dulu.
class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    this.initialMode = AuthMode.signIn,
    this.redirectTo = '/',
  });

  final AuthMode initialMode;
  final String redirectTo;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  late AuthMode _mode = widget.initialMode;
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  /// Diisi setelah daftar berhasil tetapi email perlu dikonfirmasi.
  String? _pendingConfirmEmail;

  bool get _isSignUp => _mode == AuthMode.signUp;

  /// Di web, link di email kembali ke alamat yang sedang dipakai
  /// (mis. http://localhost:65205), jadi port acak `flutter run` tetap jalan.
  /// URL ini harus diizinkan di Supabase: Authentication -> URL Configuration
  /// -> Redirect URLs (mis. `http://localhost:*/**`).
  String? get _redirectUrl => kIsWeb ? Uri.base.origin : null;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _switchMode(AuthMode mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      _error = null;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    try {
      if (_isSignUp) {
        final res = await supabase.auth.signUp(
          email: email,
          password: password,
          // Dibaca trigger handle_new_user -> profiles.display_name
          data: {'full_name': _nameCtrl.text.trim()},
          emailRedirectTo: _redirectUrl,
        );
        if (res.session == null) {
          // "Confirm email" aktif: tunggu pengguna klik link di email.
          setState(() => _pendingConfirmEmail = email);
          return;
        }
      } else {
        await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
      }
      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(widget.redirectTo, (r) => false);
    } on AuthException catch (e) {
      setState(() => _error = _friendlyError(e));
    } catch (_) {
      setState(() => _error =
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (!_isValidEmail(email)) {
      setState(() => _error = 'Isi email Anda dulu, lalu ketuk "Lupa kata sandi?".');
      return;
    }
    try {
      await supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: _redirectUrl,
      );
      messenger.showSnackBar(SnackBar(
        content: Text('Link atur ulang kata sandi dikirim ke $email'),
      ));
    } on AuthException catch (e) {
      setState(() => _error = _friendlyError(e));
    }
  }

  /// Pesan error Supabase dalam bahasa Indonesia.
  String _friendlyError(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Cek kotak masuk Anda.';
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return 'Email ini sudah terdaftar. Silakan masuk.';
    }
    if (msg.contains('password') && msg.contains('at least')) {
      return 'Kata sandi terlalu pendek (minimal 6 karakter).';
    }
    if (e.statusCode == '429' || msg.contains('rate limit')) {
      return 'Terlalu banyak percobaan. Coba lagi beberapa menit lagi.';
    }
    return e.message;
  }

  static bool _isValidEmail(String v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.muted,
      appBar: AppBar(
        backgroundColor: AppColors.muted,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: _pendingConfirmEmail != null
                    ? _ConfirmEmailNotice(
                        email: _pendingConfirmEmail!,
                        onBackToSignIn: () => setState(() {
                          _pendingConfirmEmail = null;
                          _mode = AuthMode.signIn;
                          _passwordCtrl.clear();
                          _confirmCtrl.clear();
                        }),
                      )
                    : _buildForm(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: TripsyLogo(size: 48)),
          const SizedBox(height: 16),
          Text(
            _isSignUp ? 'Buat akun Tripsy' : 'Selamat datang kembali',
            textAlign: TextAlign.center,
            style: serif(size: 26, weight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            _isSignUp
                ? 'Mulai rencanakan perjalanan impian Anda'
                : 'Masuk untuk melanjutkan rencana perjalanan',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.mutedForeground),
          ),
          const SizedBox(height: 24),
          SegmentedButton<AuthMode>(
            segments: const [
              ButtonSegment(value: AuthMode.signIn, label: Text('Masuk')),
              ButtonSegment(value: AuthMode.signUp, label: Text('Daftar')),
            ],
            selected: {_mode},
            showSelectedIcon: false,
            onSelectionChanged:
                _loading ? null : (s) => _switchMode(s.first),
          ),
          const SizedBox(height: 24),
          if (_isSignUp) ...[
            TextFormField(
              controller: _nameCtrl,
              enabled: !_loading,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: _input('Nama lengkap', Icons.person_outline),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Nama minimal 2 karakter'
                  : null,
            ),
            const SizedBox(height: 14),
          ],
          TextFormField(
            controller: _emailCtrl,
            enabled: !_loading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: _input('Email', Icons.mail_outline),
            validator: (v) => _isValidEmail((v ?? '').trim())
                ? null
                : 'Masukkan email yang valid',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _passwordCtrl,
            enabled: !_loading,
            obscureText: _obscure,
            textInputAction:
                _isSignUp ? TextInputAction.next : TextInputAction.done,
            autofillHints: [
              _isSignUp ? AutofillHints.newPassword : AutofillHints.password,
            ],
            onFieldSubmitted: _isSignUp ? null : (_) => _submit(),
            decoration: _input('Kata sandi', Icons.lock_outline).copyWith(
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Tampilkan' : 'Sembunyikan',
                icon: Icon(_obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
              if (_isSignUp && v.length < 6) return 'Minimal 6 karakter';
              return null;
            },
          ),
          if (_isSignUp) ...[
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirmCtrl,
              enabled: !_loading,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: _input('Ulangi kata sandi', Icons.lock_outline),
              validator: (v) =>
                  v != _passwordCtrl.text ? 'Kata sandi tidak sama' : null,
            ),
          ],
          if (!_isSignUp)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _loading ? null : _forgotPassword,
                child: const Text('Lupa kata sandi?'),
              ),
            )
          else
            const SizedBox(height: 20),
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.destructive.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.destructive),
              ),
            ),
            const SizedBox(height: 16),
          ],
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isSignUp ? 'Daftar' : 'Masuk'),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _input(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}

class _ConfirmEmailNotice extends StatelessWidget {
  const _ConfirmEmailNotice({
    required this.email,
    required this.onBackToSignIn,
  });

  final String email;
  final VoidCallback onBackToSignIn;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.mark_email_read_outlined,
            size: 56, color: AppColors.primary),
        const SizedBox(height: 16),
        Text('Cek email Anda',
            style: serif(size: 24, weight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(
          'Kami mengirim link konfirmasi ke\n$email\n\n'
          'Klik link tersebut, lalu kembali ke sini untuk masuk.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.mutedForeground, height: 1.5),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: onBackToSignIn,
            child: const Text('Kembali ke Masuk'),
          ),
        ),
      ],
    );
  }
}
