import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/network/rantau_api.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../../../core/widgets/rantau_surfaces.dart';
import '../../auth/data/auth_api.dart';
import '../../dashboard/presentation/insight_widgets.dart';
import '../data/account_repository.dart';
import 'edit_profile_page.dart';
import 'settings_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.api,
    required this.authApi,
    required this.demo,
    required this.onExitDemo,
    this.repository,
    this.onPeriod,
    this.remainingDays,
    this.onProfileChanged,
  });
  final RantauApi api;
  final AuthApi authApi;
  final bool demo;
  final VoidCallback onExitDemo;
  final AccountRepository? repository;
  final VoidCallback? onPeriod;
  final int? remainingDays;
  final ValueChanged<String>? onProfileChanged;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final AccountRepository _repository =
      widget.repository ?? ReadOnlyAccountRepository(widget.authApi);
  AccountDetails? _profile;
  bool _loading = true, _leaving = false, _changingAvatar = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    if (!widget.demo) {
      _load();
    } else {
      _loading = false;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await _repository.load();
      if (mounted) setState(() => _profile = p);
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final p = _profile;
    if (p == null || _leaving) return;
    final updated = await Navigator.push<AccountDetails>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfilePage(repository: _repository, profile: p),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _profile = updated);
      widget.onProfileChanged?.call(updated.name);
    }
  }

  Future<void> _avatar() async {
    if (_changingAvatar || _leaving) return;
    if (!_repository.avatarEditable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr("Unggah foto belum tersedia dari server."))),
      );
      return;
    }
    final sample = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.all(20),
            child: Text(tr("Foto pada preview lokal")),
          ),
          ListTile(
            leading: const Icon(Icons.photo_outlined),
            title: Text(tr("Gunakan foto contoh Figma")),
            onTap: () => Navigator.pop(context, true),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(tr("Gunakan inisial nama")),
            onTap: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
    if (sample == null || !mounted) return;
    setState(() => _changingAvatar = true);
    try {
      final p = await _repository.setAvatar(sample);
      if (mounted) setState(() => _profile = p);
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _changingAvatar = false);
    }
  }

  Future<void> _logout() async {
    if (_leaving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 32),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr("Yakin Untuk Keluar Dari Akun?"),
                  textAlign: TextAlign.center,
                  style: financeHeading(context),
                ),
                const SizedBox(height: 44),
                FinanceAction(
                  label: tr("Ya, Keluar"),
                  danger: true,
                  onPressed: () => Navigator.pop(context, true),
                ),
                const SizedBox(height: 24),
                FinanceAction(
                  label: tr("Batal"),
                  secondary: true,
                  onPressed: () => Navigator.pop(context, false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _leaving = true);
    try {
      await widget.api.logout();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.api.signedIn
                  ? authErrorMessage(e)
                  : tr(
                      "Sesi lokal sudah dihapus. Pencabutan sesi server belum dapat dikonfirmasi.",
                    ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _leaving = false);
    }
  }

  Widget _menu(
    String icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) => RantauPressSurface(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: InsightPanel(
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          FinanceIcon(icon),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final p = _profile;
    return FinancePage(
      onRefresh: widget.demo ? null : _load,
      children: [
        FinanceHeader(
          tr("Profil Saya"),
          tr("Akun dan preferensi RANTAU+."),
          back: false,
        ),
        if (widget.demo)
          FinanceEmpty(
            title: tr("Masuk untuk melihat profilmu"),
            message: tr("Profil dan preferensi bersifat pribadi."),
            actionLabel: tr("Masuk atau daftar"),
            onAction: widget.onExitDemo,
          )
        else if (_loading)
          const Center(child: CircularProgressIndicator())
        else ...[
          if (_error != null) FinanceError(_error!, onRetry: _load),
          if (p != null) ...[
            Center(
              child: SizedBox(
                width: 208,
                height: 208,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipOval(
                        child: p.avatarAsset == null
                            ? ColoredBox(
                                color: AppColors.lightBlue,
                                child: Center(
                                  child: Text(
                                    _initials(p.name),
                                    style: const TextStyle(
                                      fontSize: 54,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              )
                            : Image.asset(
                                p.avatarAsset!,
                                fit: BoxFit.cover,
                                cacheWidth: 640,
                                excludeFromSemantics: true,
                              ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: IconButton(
                        tooltip: tr("Ubah foto profil"),
                        onPressed: _changingAvatar ? null : _avatar,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: SvgPicture.asset(
                          'assets/finance/camera.svg',
                          width: 43,
                          height: 43,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              p.name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 8),
            Text(
              p.email,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            _menu(
              'user',
              tr("Edit Profil"),
              tr("Perbarui nama dan data pribadi."),
              _edit,
            ),
            const SizedBox(height: 16),
            _menu(
              'settings',
              tr("Pengaturan"),
              tr("Pilih pengingat yang kamu butuhkan."),
              () {
                Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SettingsPage(
                      repository: _repository,
                      remainingDays: widget.remainingDays,
                      onPeriod: widget.onPeriod ?? () {},
                    ),
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 48),
          FinanceAction(
            label: tr("Keluar"),
            danger: true,
            busy: _leaving,
            onPressed: _logout,
          ),
        ],
      ],
    );
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final letters = parts.take(2).map((p) => p.characters.first.toUpperCase());
  return letters.isEmpty ? '?' : letters.join();
}
