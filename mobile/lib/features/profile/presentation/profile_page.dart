import 'package:flutter/material.dart';

import '../../../core/network/rantau_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand.dart';
import '../../auth/data/auth_api.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.api,
    required this.authApi,
    required this.demo,
    required this.onExitDemo,
  });

  final RantauApi api;
  final AuthApi authApi;
  final bool demo;
  final VoidCallback onExitDemo;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Future<AccountProfile>? _profile;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    if (!widget.demo) _profile = widget.authApi.me();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari Rantau+?'),
        content: const Text(
          'Kamu perlu masuk lagi untuk melihat data keuanganmu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _leaving = true);
    // Gerbang sesi di RantauApp kembali ke layar Masuk.
    await widget.api.logout();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (widget.demo) ...[
            const Center(child: RantauMascot(width: 120)),
            const SizedBox(height: 16),
            Text(
              'Kamu sedang melihat data demo.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Masuk atau daftar untuk mengatur keuanganmu sendiri.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: widget.onExitDemo,
              child: const Text('Masuk atau daftar'),
            ),
          ] else ...[
            FutureBuilder<AccountProfile>(
              future: _profile,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Column(
                    children: [
                      Text(describeError(snapshot.error!)),
                      TextButton(
                        onPressed: () =>
                            setState(() => _profile = widget.authApi.me()),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  );
                }
                final profile = snapshot.data;
                if (profile == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.embunPagi,
                      foregroundColor: AppColors.ombakTua,
                      child: Text(_initials(profile.name)),
                    ),
                    title: Text(
                      profile.name,
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(profile.email),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _leaving ? null : _logout,
              icon: const Icon(Icons.logout),
              label: Text(_leaving ? 'Memproses…' : 'Keluar'),
            ),
          ],
        ],
      ),
    );
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final letters = parts.take(2).map((p) => p.characters.first.toUpperCase());
  return letters.isEmpty ? '?' : letters.join();
}
