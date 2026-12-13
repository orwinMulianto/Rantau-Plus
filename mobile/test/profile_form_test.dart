import 'dart:async';
import 'package:flutter/material.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rantau_plus/core/theme/app_theme.dart';
import 'package:rantau_plus/features/profile/data/account_repository.dart';
import 'package:rantau_plus/features/profile/presentation/edit_profile_page.dart';
import 'package:rantau_plus/features/profile/presentation/settings_page.dart';

class FormAccountRepository implements AccountRepository {
  FormAccountRepository({this.city = 'Surabaya'});
  final String city;
  Completer<AccountDetails>? pending;
  final patches = <Map<String, String?>>[];
  @override
  bool get editable => true;
  @override
  bool get phoneEditable => false;
  @override
  bool get avatarEditable => false;
  @override
  bool get preferencesEditable => false;
  @override
  Future<AccountDetails> load() async =>
      AccountDetails(name: 'Tony', email: 'tony@example.test', city: city);
  @override
  Future<AccountDetails> save({
    String? name,
    String? phone,
    String? city,
    String? timezone,
  }) async {
    patches.add({
      'name': name,
      'phone': phone,
      'city': city,
      'timezone': timezone,
    });
    if (pending != null) return pending!.future;
    return AccountDetails(
      name: name ?? 'Tony',
      email: 'tony@example.test',
      city: city ?? this.city,
      timezone: timezone ?? 'Asia/Jakarta',
    );
  }

  @override
  Future<AccountDetails> setAvatar(bool useSample) async =>
      throw const AccountFeatureUnavailable();
  @override
  Future<AccountPreferences> preferences() async =>
      throw const AccountFeatureUnavailable();
  @override
  Future<void> savePreferences(AccountPreferences preferences) async =>
      throw const AccountFeatureUnavailable();
}

Finder profileField(String key) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

Future<void> showProfileForm(
  WidgetTester tester,
  FormAccountRepository repository, {
  void Function(AccountDetails?)? onResult,
}) async {
  tester.view.physicalSize = const Size(900, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final profile = await repository.load();
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              final result = await Navigator.push<AccountDetails>(
                context,
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    body: EditProfilePage(
                      repository: repository,
                      profile: profile,
                    ),
                  ),
                ),
              );
              onResult?.call(result);
            },
            child: const Text('Open profile'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open profile'));
  await tester.pumpAndSettle();
}

Future<void> pressSave(WidgetTester tester) async {
  await tester.pump();
  final save = find.descendant(
    of: find.byKey(const Key('profile-save')),
    matching: find.byType(FilledButton),
  );
  await tester.ensureVisible(save);
  await tester.tap(save);
  await tester.pump();
}

void main() {
  testWidgets('profile form offers account timezone without enabling phone', (
    tester,
  ) async {
    final repository = FormAccountRepository();
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: EditProfilePage(
            repository: repository,
            profile: await repository.load(),
          ),
        ),
      ),
    );
    final timezone = find.byKey(const Key('profile-timezone'));
    expect(timezone, findsOneWidget);
    final phone = find.descendant(
      of: find.byKey(const Key('profile-phone')),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(phone).enabled, isFalse);
  });
  testWidgets(
    'name-only update sends partial fields and allows legacy empty city',
    (tester) async {
      final repository = FormAccountRepository(city: '');
      AccountDetails? returned;
      await showProfileForm(
        tester,
        repository,
        onResult: (value) => returned = value,
      );
      await tester.enterText(profileField('profile-name'), 'New name');
      await pressSave(tester);
      await tester.pumpAndSettle();
      expect(repository.patches, [
        {'name': 'New name', 'phone': null, 'city': null, 'timezone': null},
      ]);
      expect(returned?.name, 'New name');
      expect(find.text('Open profile'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'timezone save preserves value and never sends unsupported fields',
    (tester) async {
      final repository = FormAccountRepository();
      AccountDetails? returned;
      await showProfileForm(
        tester,
        repository,
        onResult: (value) => returned = value,
      );
      await tester.enterText(profileField('profile-timezone'), 'Asia/Jayapura');
      await pressSave(tester);
      await tester.pumpAndSettle();
      expect(repository.patches.single, {
        'name': null,
        'phone': null,
        'city': null,
        'timezone': 'Asia/Jayapura',
      });
      expect(returned?.timezone, 'Asia/Jayapura');
    },
  );
  testWidgets('invalid timezone is shown inline without persistence', (
    tester,
  ) async {
    final repository = FormAccountRepository();
    await showProfileForm(tester, repository);
    await tester.enterText(profileField('profile-timezone'), 'Local');
    await pressSave(tester);
    await tester.pumpAndSettle();
    expect(repository.patches, isEmpty);
    expect(
      find.text('Gunakan nama zona waktu seperti Asia/Jakarta atau UTC.'),
      findsOneWidget,
    );
  });
  testWidgets('pending save ignores repeat tap and failure keeps the draft', (
    tester,
  ) async {
    final repository = FormAccountRepository()
      ..pending = Completer<AccountDetails>();
    await showProfileForm(tester, repository);
    await tester.enterText(profileField('profile-city'), 'Malang');
    await pressSave(tester);
    await pressSave(tester);
    expect(repository.patches, hasLength(1));
    repository.pending!.completeError(
      const ApiFailure(
        'Periksa nama, kota, dan zona waktu profil.',
        400,
        code: 'INVALID_PROFILE',
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(profileField('profile-city')).controller?.text,
      'Malang',
    );
    expect(find.byType(EditProfilePage), findsOneWidget);
    expect(
      find.text('Periksa nama, kota, dan zona waktu profil.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('profile editing does not enable notification preferences', (
    tester,
  ) async {
    final repository = FormAccountRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: SettingsPage(repository: repository, onPeriod: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Penyimpanan preferensi belum tersedia dari server.'),
      findsOneWidget,
    );
    for (final control in tester.widgetList<Switch>(find.byType(Switch))) {
      expect(control.onChanged, isNull);
    }
    expect(tester.takeException(), isNull);
  });
}
