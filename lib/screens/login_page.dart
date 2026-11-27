import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'admin_page.dart';
import 'form_pendaftaran_page.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final result = await ApiService.login(_email.text.trim(), _password.text);
      if (!mounted) return;
      final page = result['role'] == 'admin'
          ? const AdminPage()
          : const FormPendaftaranPage();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => page),
        (_) => false,
      );
    } on ApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 820) {
            return Row(
              children: [
                const Expanded(flex: 11, child: _WelcomePanel()),
                Expanded(
                  flex: 9,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 48,
                        vertical: 36,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 430),
                        child: _buildLoginForm(context, desktop: true),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _BrandMark(compact: true),
                      const SizedBox(height: 34),
                      _buildLoginForm(context),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoginForm(BuildContext context, {bool desktop = false}) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (desktop) ...[
            const _Eyebrow(label: 'PORTAL PENDAFTARAN'),
            const SizedBox(height: 18),
          ],
          Text(
            'Selamat datang',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: const Color(0xFF183D3A),
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'Masuk ke akun Anda untuk melanjutkan proses pendaftaran.',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: const Color(0xFF72807A), height: 1.55),
          ),
          const SizedBox(height: 30),
          if (!desktop)
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFE7ECE8)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x10183D3A),
                    blurRadius: 28,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: _formFields(context),
            )
          else
            _formFields(context),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Flexible(
                child: Text(
                  'Belum punya akun?',
                  style: TextStyle(color: Color(0xFF72807A)),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const RegisterPage()),
                ),
                child: const Text(
                  'Daftar sekarang',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'Aman • Praktis • Transparan',
              style: TextStyle(
                color: Color(0xFF98A49E),
                fontSize: 12,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formFields(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Alamat email',
            prefixIcon: Icon(Icons.alternate_email_rounded),
          ),
          validator: (value) {
            final email = value?.trim() ?? '';
            if (email.isEmpty || !email.contains('@')) {
              return 'Masukkan alamat email yang valid';
            }
            return null;
          },
        ),
        const SizedBox(height: 15),
        TextFormField(
          controller: _password,
          obscureText: _hidePassword,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _login(),
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              tooltip: _hidePassword
                  ? 'Tampilkan password'
                  : 'Sembunyikan password',
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(
                _hidePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
          validator: (value) =>
              (value == null || value.isEmpty) ? 'Password wajib diisi' : null,
        ),
        const SizedBox(height: 22),
        ElevatedButton(
          onPressed: _loading ? null : _login,
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Masuk ke akun'),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 19),
                  ],
                ),
        ),
      ],
    );
  }
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: double.infinity,
      padding: const EdgeInsets.fromLTRB(52, 42, 44, 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF183D3A), Color(0xFF23584F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _BrandMark(onDark: true),
          const Spacer(),
          const _Eyebrow(label: 'LAYANAN DIGITAL TERPADU', onDark: true),
          const SizedBox(height: 20),
          Text(
            'Semua urusan,\nlebih mudah.',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.12,
              letterSpacing: -1.2,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Ajukan pendaftaran kapan saja. Pantau setiap prosesnya dalam satu tempat.',
            style: TextStyle(
              color: Color(0xFFD4E4DC),
              fontSize: 16,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 38),
          const _FeatureCard(
            icon: Icons.fact_check_outlined,
            title: 'Proses yang transparan',
            subtitle: 'Status pengajuan diperbarui langsung',
          ),
          const SizedBox(height: 14),
          const _FeatureCard(
            icon: Icons.verified_user_outlined,
            title: 'Data lebih terjaga',
            subtitle: 'Informasi Anda dikelola dengan aman',
          ),
          const Spacer(),
          const Row(
            children: [
              Icon(Icons.circle, size: 8, color: Color(0xFF8FD1B8)),
              SizedBox(width: 9),
              Text(
                'Pendaftaran online, tanpa antre',
                style: TextStyle(color: Color(0xFFD4E4DC), fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: const Color(0xFFA8D8C1)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFD4E4DC),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.onDark = false, this.compact = false});

  final bool onDark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final titleColor = onDark ? Colors.white : const Color(0xFF183D3A);
    final subtitleColor = onDark
        ? const Color(0xFFD4E4DC)
        : const Color(0xFF72807A);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 48 : 46,
          height: compact ? 48 : 46,
          decoration: BoxDecoration(
            color: onDark ? Colors.white.withValues(alpha: 0.12) : Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: onDark ? null : Border.all(color: const Color(0xFFE6ECE7)),
          ),
          child: Icon(
            Icons.assignment_turned_in_rounded,
            color: onDark ? Colors.white : const Color(0xFF168477),
            size: 25,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DAFTAR.ID',
              style: TextStyle(
                color: titleColor,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Layanan pendaftaran online',
              style: TextStyle(color: subtitleColor, fontSize: 11),
            ),
          ],
        ),
      ],
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow({required this.label, this.onDark = false});

  final String label;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final color = onDark ? const Color(0xFF9ED7BE) : const Color(0xFF168477);
    return Row(
      children: [
        Container(width: 20, height: 2, color: color),
        const SizedBox(width: 9),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}
