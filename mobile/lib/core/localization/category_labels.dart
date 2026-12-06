import '../../l10n/app_strings.dart';

/// Custom names are account data and are never translated by matching their text.
String categoryLabel(String name, {required bool isDefault}) =>
    isDefault ? tr(name) : name;
