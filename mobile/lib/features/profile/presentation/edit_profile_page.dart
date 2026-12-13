import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../../auth/data/auth_api.dart';
import '../../plans/presentation/plan_widgets.dart';
import '../data/account_repository.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({
    super.key,
    required this.repository,
    required this.profile,
  });
  final AccountRepository repository;
  final AccountDetails profile;
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _email = TextEditingController(text: widget.profile.email);
  late final _phone = TextEditingController(text: widget.profile.phone);
  late final _city = TextEditingController(text: widget.profile.city);
  late final _timezone = TextEditingController(text: widget.profile.timezone);
  bool _busy = false, _submitted = false, _dirty = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _city.dispose();
    _timezone.dispose();
    super.dispose();
  }

  void _changed(String _) => setState(() {
    _dirty = _hasChanges;
    _error = null;
  });
  bool get _hasChanges =>
      _name.text.trim() != widget.profile.name ||
      _city.text.trim() != widget.profile.city ||
      _timezone.text.trim() != widget.profile.timezone ||
      (widget.repository.phoneEditable &&
          _phone.text.trim() != widget.profile.phone);

  String? _timezoneError(String? value) {
    final text = (value ?? '').trim();
    if (text.length <= 100 &&
        (text == 'UTC' ||
            RegExp(r'^[A-Za-z0-9_+-]+(/[A-Za-z0-9_+-]+)+$').hasMatch(text))) {
      return null;
    }
    return tr('Gunakan nama zona waktu seperti Asia/Jakarta atau UTC.');
  }

  String? _phoneError(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final digits = text.replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^\+?[0-9]{8,15}$').hasMatch(digits)
        ? null
        : tr("Masukkan nomor WhatsApp yang valid (8–15 digit).");
  }

  String? _cityError(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty && widget.profile.city.isEmpty) return null;
    if (text.isEmpty) return tr("Kota perantauan wajib diisi.");
    return text.runes.length > 100 ||
            RegExp(r'[\x00-\x1F\x7F-\x9F]').hasMatch(text)
        ? tr("Masukkan nama kota yang valid, maksimal 100 karakter.")
        : null;
  }

  Future<void> _save() async {
    if (_busy || !widget.repository.editable || !_hasChanges) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final p = await widget.repository.save(
        name: _name.text.trim() == widget.profile.name
            ? null
            : _name.text.trim(),
        phone:
            !widget.repository.phoneEditable ||
                _phone.text.trim() == widget.profile.phone
            ? null
            : _phone.text.trim(),
        city: _city.text.trim() == widget.profile.city
            ? null
            : _city.text.trim(),
        timezone: _timezone.text.trim() == widget.profile.timezone
            ? null
            : _timezone.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, p);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = authErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return PlanFormLayout(
      title: tr("Edit Profil"),
      subtitle: tr("Pastikan informasi akun tetap akurat."),
      busy: _busy,
      dirty: _dirty,
      children: [
        if (!widget.repository.editable) ...[
          RantauNotice(
            tr(
              "Perubahan profil belum tersedia dari server. Data akun tetap bisa dilihat.",
            ),
          ),
          const SizedBox(height: 24),
        ],
        Form(
          key: _form,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            children: [
              RantauLabeledField(
                fieldKey: const Key('profile-name'),
                label: tr("Nama Lengkap"),
                controller: _name,
                enabled: !_busy && widget.repository.editable,
                validator: AuthValidation.name,
                textCapitalization: TextCapitalization.words,
                onChanged: _changed,
              ),
              const SizedBox(height: 24),
              RantauLabeledField(
                label: tr("Email (tidak dapat diubah)"),
                controller: _email,
                readOnly: true,
              ),
              const SizedBox(height: 24),
              RantauLabeledField(
                fieldKey: const Key('profile-phone'),
                label: tr("Nomor WhatsApp (opsional)"),
                controller: _phone,
                enabled: !_busy && widget.repository.phoneEditable,
                validator: _phoneError,
                keyboardType: TextInputType.phone,
                inputFormatters: [LengthLimitingTextInputFormatter(24)],
                onChanged: _changed,
              ),
              if (!widget.repository.phoneEditable) ...[
                const SizedBox(height: 8),
                RantauNotice(tr('Nomor WhatsApp belum dapat disimpan.')),
              ],
              const SizedBox(height: 24),
              RantauLabeledField(
                fieldKey: const Key('profile-city'),
                label: tr("Kota Perantauan"),
                controller: _city,
                enabled: !_busy && widget.repository.editable,
                validator: _cityError,
                textCapitalization: TextCapitalization.words,
                onChanged: _changed,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 24),
              RantauLabeledField(
                fieldKey: const Key('profile-timezone'),
                label: tr('Zona waktu akun'),
                controller: _timezone,
                enabled: !_busy && widget.repository.editable,
                validator: _timezoneError,
                onChanged: _changed,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 8),
              RantauNotice(
                tr(
                  'Contoh: Asia/Jakarta, Asia/Makassar, Asia/Jayapura, atau UTC. Perubahan zona waktu memuat ulang tanggal dan ringkasan; histori tidak diubah.',
                ),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 20),
          FinanceError(_error!),
        ],
        const SizedBox(height: 44),
        FinanceAction(
          key: const Key('profile-save'),
          label: tr("Simpan Perubahan"),
          busy: _busy,
          onPressed:
              !widget.repository.editable ||
                  !_hasChanges ||
                  (_submitted &&
                      (AuthValidation.name(_name.text) != null ||
                          (widget.repository.phoneEditable &&
                              _phoneError(_phone.text) != null) ||
                          _cityError(_city.text) != null ||
                          _timezoneError(_timezone.text) != null))
              ? null
              : _save,
        ),
      ],
    );
  }
}
