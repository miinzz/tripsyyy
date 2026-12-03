import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show supabase;
import '../theme.dart';
import '../widgets/asset_photo.dart';
import '../widgets/tripsy_logo.dart';

enum AuthMode { signIn, signUp }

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
  String? _pendingConfirmEmail;

  bool get _isSignUp => _mode == AuthMode.signUp;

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
    if (mode == _mode || _loading) return;
    setState(() {
      _mode = mode;
      _error = null;
      _formKey.currentState?.reset();
    });
  }

  void _goBack() {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      nav.pushNamedAndRemoveUntil('/', (r) => false);
    }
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
          data: {'full_name': _nameCtrl.text.trim()},
          emailRedirectTo: _redirectUrl,
        );
        if (res.session == null) {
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
      setState(
          () => _error = 'Isi email Anda dulu, lalu ketuk "Lupa kata sandi?".');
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
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: wide ? _buildWide(context) : _buildNarrow(context),
    );
  }

  Widget _buildWide(BuildContext context) {
    return SafeArea(
      child: Row(
        children: [
          Expanded(
            flex: 11,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: _AuthVisual(mode: _mode, showBrand: true),
              ),
            ),
          ),
          Expanded(
            flex: 9,
            child: Stack(
              children: [
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 48,
                      vertical: 72,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: _buildContent(headingSize: 34),
                    ),
                  ),
                ),
                Positioned(
                  top: 20,
                  left: 24,
                  child: _BackButton(onTap: _goBack, onDark: false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNarrow(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    const sheetOverlap = 28.0;
    final visualHeight = 300 + topInset;

    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(
            height: visualHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _AuthVisual(
                  mode: _mode,
                  showBrand: false,
                  compact: true,
                  bottomPadding: sheetOverlap + 20,
                ),
                Positioned(
                  top: topInset + 12,
                  left: 16,
                  child: _BackButton(onTap: _goBack, onDark: true),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -sheetOverlap),
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: _buildContent(headingSize: 26),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent({required double headingSize}) {
    if (_pendingConfirmEmail != null) {
      return _ConfirmEmailNotice(
        email: _pendingConfirmEmail!,
        onBackToSignIn: () => setState(() {
          _pendingConfirmEmail = null;
          _mode = AuthMode.signIn;
          _passwordCtrl.clear();
          _confirmCtrl.clear();
        }),
      );
    }
    return _buildForm(headingSize);
  }

  Widget _buildForm(double headingSize) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topLeft,
              children: [...previous, if (current != null) current],
            ),
            child: Column(
              key: ValueKey(_mode),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isSignUp ? 'Buat akun baru' : 'Selamat datang kembali',
                  style: serif(
                    size: headingSize,
                    weight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isSignUp
                      ? 'Daftar gratis dan mulai susun perjalanan impian Anda.'
                      : 'Masuk untuk melanjutkan rencana perjalanan Anda.',
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _ModeToggle(
            mode: _mode,
            onChanged: _loading ? null : _switchMode,
          ),
          const SizedBox(height: 24),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _isSignUp
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _Field(
                      label: 'Nama lengkap',
                      child: TextFormField(
                        controller: _nameCtrl,
                        enabled: !_loading,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.name],
                        decoration:
                            _input('Nama sesuai identitas', Icons.person_outline),
                        validator: (v) => (v == null || v.trim().length < 2)
                            ? 'Nama minimal 2 karakter'
                            : null,
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          _Field(
            label: 'Email',
            child: TextFormField(
              controller: _emailCtrl,
              enabled: !_loading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: _input('nama@email.com', Icons.mail_outline),
              validator: (v) => _isValidEmail((v ?? '').trim())
                  ? null
                  : 'Masukkan email yang valid',
            ),
          ),
          const SizedBox(height: 16),
          _Field(
            label: 'Kata sandi',
            trailing: _isSignUp
                ? null
                : _LinkText(
                    label: 'Lupa kata sandi?',
                    onTap: _loading ? null : _forgotPassword,
                  ),
            child: TextFormField(
              controller: _passwordCtrl,
              enabled: !_loading,
              obscureText: _obscure,
              textInputAction:
                  _isSignUp ? TextInputAction.next : TextInputAction.done,
              autofillHints: [
                _isSignUp ? AutofillHints.newPassword : AutofillHints.password,
              ],
              onFieldSubmitted: _isSignUp ? null : (_) => _submit(),
              decoration: _input(
                _isSignUp ? 'Minimal 6 karakter' : 'Masukkan kata sandi',
                Icons.lock_outline,
              ).copyWith(
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Tampilkan' : 'Sembunyikan',
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                  color: AppColors.mutedForeground,
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
                if (_isSignUp && v.length < 6) return 'Minimal 6 karakter';
                return null;
              },
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _isSignUp
                ? Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: _Field(
                      label: 'Ulangi kata sandi',
                      child: TextFormField(
                        controller: _confirmCtrl,
                        enabled: !_loading,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: _input(
                          'Ketik ulang kata sandi',
                          Icons.lock_reset_outlined,
                        ),
                        validator: (v) => v != _passwordCtrl.text
                            ? 'Kata sandi tidak sama'
                            : null,
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 24),
          if (_error != null) ...[
            _ErrorBanner(message: _error!),
            const SizedBox(height: 16),
          ],
          _PrimaryButton(
            label: _isSignUp ? 'Buat akun' : 'Masuk',
            loading: _loading,
            onPressed: _submit,
          ),
          const SizedBox(height: 24),
          Center(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _isSignUp ? 'Sudah punya akun? ' : 'Belum punya akun? ',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.mutedForeground,
                  ),
                ),
                _LinkText(
                  label: _isSignUp ? 'Masuk' : 'Daftar sekarang',
                  onTap: () => _switchMode(
                    _isSignUp ? AuthMode.signIn : AuthMode.signUp,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _input(String hint, IconData icon) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 15),
      prefixIcon: Icon(icon, size: 20),
      prefixIconColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? AppColors.primary
            : AppColors.mutedForeground,
      ),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      disabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.primary, 1.5),
      errorBorder: border(AppColors.destructive),
      focusedErrorBorder: border(AppColors.destructive, 1.5),
    );
  }
}

class _AuthVisual extends StatelessWidget {
  const _AuthVisual({
    required this.mode,
    required this.showBrand,
    this.compact = false,
    this.bottomPadding = 40,
  });

  final AuthMode mode;
  final bool showBrand;
  final bool compact;
  final double bottomPadding;

  static const _slides = {
    AuthMode.signIn: (
      image: 'https://i.ibb.co.com/DfBV597h/beranda-welcome-image.jpg',
      tag: 'Jelajahi Indonesia',
      title: 'Petualangan berikutnya\nsudah menunggu.',
      subtitle:
          'Semua rencana perjalanan Anda tersimpan rapi, tinggal berangkat.',
    ),
    AuthMode.signUp: (
      image: 'https://i.ibb.co.com/S4dFxfry/Raja-Ampat-Islands.png',
      tag: 'Raja Ampat, Papua Barat',
      title: 'Rencanakan perjalanan\nimpian dalam hitungan menit.',
      subtitle:
          'Susun itinerary harian, atur anggaran, dan biarkan AI membantu Anda.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final slide = _slides[mode]!;
    final pad = compact ? 24.0 : 40.0;

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: AssetPhoto(
            slide.image,
            key: ValueKey(slide.image),
            semanticLabel: slide.tag,
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.35, 1],
              colors: [
                Color(0x66000000),
                Color(0x1A000000),
                Color(0xCC0B1220),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            pad,
            compact ? MediaQuery.paddingOf(context).top + 16 : pad,
            pad,
            bottomPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (showBrand) ...[
                    const TripsyLogo(size: 32),
                    const SizedBox(width: 10),
                    const Text(
                      'Tripsy',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                  const Spacer(),
                  _GlassPill(
                    icon: Icons.location_on_outlined,
                    label: slide.tag,
                  ),
                ],
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.08),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.bottomLeft,
                  children: [...previous, if (current != null) current],
                ),
                child: Column(
                  key: ValueKey(mode),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      slide.title,
                      style: serif(
                        size: compact ? 26 : 42,
                        weight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Text(
                        slide.subtitle,
                        style: TextStyle(
                          fontSize: compact ? 14 : 16,
                          height: 1.5,
                          color: AppColors.white80,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: Colors.white),
              const SizedBox(width: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(
                  label,
                  key: ValueKey(label),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap, required this.onDark});

  final VoidCallback onTap;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Kembali',
      onPressed: onTap,
      icon: const Icon(Icons.arrow_back_rounded, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size(42, 42),
        backgroundColor:
            onDark ? Colors.white.withValues(alpha: 0.2) : AppColors.muted,
        foregroundColor: onDark ? Colors.white : AppColors.foreground,
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.mode, required this.onChanged});

  final AuthMode mode;
  final ValueChanged<AuthMode>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: mode == AuthMode.signIn
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140F172A),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final m in AuthMode.values)
                Expanded(
                  child: MouseRegion(
                    cursor: onChanged == null
                        ? SystemMouseCursors.basic
                        : SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onChanged == null ? null : () => onChanged!(m),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: m == mode
                                ? AppColors.foreground
                                : AppColors.mutedForeground,
                          ),
                          child: Text(m == AuthMode.signIn ? 'Masuk' : 'Daftar'),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child, this.trailing});

  final String label;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.foreground,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _LinkText extends StatelessWidget {
  const _LinkText({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.7),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.destructive.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.destructive.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline,
              size: 18, color: AppColors.destructive),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.destructive,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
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
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: AppColors.primarySoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.mark_email_read_outlined,
              size: 34, color: AppColors.primary),
        ),
        const SizedBox(height: 20),
        Text('Cek email Anda', style: serif(size: 26, weight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(
          'Kami mengirim link konfirmasi ke\n$email\n\n'
          'Klik link tersebut, lalu kembali ke sini untuk masuk.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.mutedForeground, height: 1.5),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: _PrimaryButton(
            label: 'Kembali ke Masuk',
            loading: false,
            onPressed: onBackToSignIn,
          ),
        ),
      ],
    );
  }
}
