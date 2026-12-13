import 'package:rantau_plus/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/food_api.dart';
import '../data/food_location.dart';
import 'food_detail_page.dart';

class FoodPage extends StatefulWidget {
  const FoodPage({
    super.key,
    required this.api,
    required this.onOpen,
    this.locationGateway = const DeviceFoodLocation(),
  });
  final FoodApi api;
  final ValueChanged<FoodPlace> onOpen;
  final FoodLocationGateway locationGateway;
  @override
  State<FoodPage> createState() => _FoodPageState();
}

class _FoodPageState extends State<FoodPage> {
  final _form = GlobalKey<FormState>();
  final _query = TextEditingController();
  final _budget = TextEditingController();
  final _radius = TextEditingController(text: '2 km');
  final _area = TextEditingController();
  FoodCoordinates? _location;
  List<FoodPlace>? _places;
  String? _notice;
  String? _error;
  FoodLocationFailure? _locationError;
  bool _intro = true, _locating = false, _busy = false, _submitted = false;
  @override
  void dispose() {
    _query.dispose();
    _budget.dispose();
    _radius.dispose();
    _area.dispose();
    super.dispose();
  }

  Future<void> _requestLocation() async {
    if (_locating || _busy) return;
    setState(() {
      _locating = true;
      _error = null;
      _locationError = null;
    });
    try {
      final location = await widget.locationGateway.request();
      if (mounted) {
        setState(() {
          _location = location;
          _intro = false;
          _places = null;
          _notice = null;
        });
      }
    } on FoodLocationFailure catch (e) {
      if (mounted) {
        setState(() {
          _locationError = e;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Lokasi belum berhasil diperoleh. '
              'Coba lagi atau pilih area secara manual.',
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _search() async {
    if (_busy || _locating) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _places = null;
      _notice = null;
    });
    final budget = int.parse(_budget.text);
    final location = _location;
    try {
      // Lokasi perangkat memakai endpoint makan; area teks hanya bisa lewat
      // chat karena endpoint tidak menerima area atau kata kunci.
      final result = location != null
          ? await widget.api.nearby(location: location, budget: budget)
          : FoodResults(
              await widget.api.search(
                query: _query.text,
                budget: budget,
                area: _area.text,
              ),
            );
      if (mounted) {
        setState(() {
          _places = result.places;
          _notice = result.notice;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _changed(String _) {
    if (_places != null || _error != null) {
      setState(() {
        _places = null;
        _notice = null;
        _error = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return FinancePage(
      children: [
        FinanceHeader(
          tr("Rekomendasi Makan"),
          _intro
              ? tr("Pilihan makan berdasarkan anggaran dan lokasi.")
              : tr("Sesuaikan pencarian dengan sisa uangmu."),
        ),
        if (_intro) ...[
          const SizedBox(height: 52),
          Center(
            child: Image.asset(
              'assets/finance/empty_mascot.png',
              width: 208,
              height: 180,
              cacheWidth: 640,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(height: 60),
          Text(
            tr("Boleh gunakan lokasimu?"),
            textAlign: TextAlign.center,
            style: financeHeading(context),
          ),
          const SizedBox(height: 10),
          Text(
            tr(
              "Lokasi digunakan untuk menemukan tempat makan terdekat. Kamu bisa memilih area secara manual.",
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 28),
          FinanceAction(
            label: tr("Izinkan Lokasi"),
            busy: _locating,
            onPressed: () => unawaited(_requestLocation()),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _locating
                ? null
                : () => setState(() {
                    _intro = false;
                    _error = null;
                    _location = null;
                  }),
            child: Text(tr("Pilih area secara manual")),
          ),
          if (_error != null) FinanceError(_error!),
          if (_locationError?.settings == true ||
              _locationError?.service == true)
            TextButton(
              onPressed: () => widget.locationGateway.openSettings(
                service: _locationError?.service ?? false,
              ),
              child: Text(tr("Buka Pengaturan")),
            ),
        ] else
          Form(
            key: _form,
            autovalidateMode: _submitted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Endpoint lokasi tidak menerima kata kunci, jadi kolom ini
                // hanya untuk pencarian area manual lewat chat.
                if (_location == null) ...[
                  RantauLabeledField(
                    label: tr("Cari makanan atau tempat"),
                    controller: _query,
                    enabled: !_busy,
                    hint: tr("Nasi, warung, ayam geprek…"),
                    onChanged: _changed,
                    validator: (v) => (v ?? '').runes.length > 120
                        ? 'Pencarian maksimal 120 karakter.'
                        : null,
                  ),
                  const SizedBox(height: 28),
                ],
                RantauLabeledField(
                  label: tr("Anggaran maksimal"),
                  controller: _budget,
                  enabled: !_busy,
                  prefixText: 'Rp ',
                  hint: tr("Masukkan anggaran"),
                  onChanged: _changed,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
                    LengthLimitingTextInputFormatter(15),
                  ],
                  validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                      ? 'Masukkan anggaran lebih dari 0.'
                      : null,
                ),
                const SizedBox(height: 28),
                if (_location == null) ...[
                  RantauLabeledField(
                    label: tr("Area pencarian"),
                    controller: _area,
                    enabled: !_busy,
                    hint: tr("Contoh: Kampus B UNAIR, Surabaya"),
                    onChanged: _changed,
                    validator: (v) =>
                        (v ?? '').trim().length < 2 ||
                            (v ?? '').runes.length > 120
                        ? 'Isi nama area antara 2–120 karakter.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: _busy || _locating ? null : _requestLocation,
                    child: Text(
                      _locating
                          ? tr("Mengambil lokasi…")
                          : tr("Gunakan lokasi perangkat"),
                    ),
                  ),
                ] else ...[
                  RantauLabeledField(
                    label: tr("Jarak dari lokasi"),
                    controller: _radius,
                    readOnly: true,
                    enabled: false,
                    helperText: tr(
                      "Radius pencarian saat ini ditetapkan layanan: 2 km. Jarak tiap tempat belum tersedia.",
                    ),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _location = null;
                            _places = null;
                            _notice = null;
                            _error = null;
                          }),
                    child: Text(tr("Ganti ke area manual")),
                  ),
                ],
                const SizedBox(height: 24),
                FinanceAction(
                  label: tr("Cari"),
                  busy: _busy,
                  onPressed: _locating ? null : _search,
                ),
                const SizedBox(height: 16),
                Text(
                  _location != null
                      ? tr(
                          "Pencarian lokasi tidak memakai kuota chat. Hasil tanpa harga ditandai; sesuaikan harga langsung di tempat.",
                        )
                      : tr(
                          "Pencarian menggunakan AI Rantau dan kuota chat. Hasil tanpa harga ditandai; sesuaikan harga langsung di tempat.",
                        ),
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 24),
                  FinanceError(_error!),
                ],
                if (_places != null) ...[
                  const SizedBox(height: 32),
                  if (_notice != null && _places!.isNotEmpty) ...[
                    RantauNotice(tr(_notice!)),
                    const SizedBox(height: 24),
                  ],
                  if (_places!.isEmpty)
                    FinanceEmpty(
                      title: tr("Belum ada rekomendasi"),
                      message: tr(
                        "Coba area lain, ubah pencarian, atau sesuaikan anggaran.",
                      ),
                    ),
                  for (final place in _places!) ...[
                    Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: AppColors.accent),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => widget.onOpen(place),
                        child: Padding(
                          padding: const EdgeInsets.all(13),
                          child: Row(
                            children: [
                              const FinanceIcon(
                                'food',
                                background: AppColors.accent,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      place.name,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      place.address.isEmpty
                                          ? tr("Alamat belum tersedia")
                                          : place.address,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  place.priceLabel,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  FoodAttributions(places: _places!),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
