import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_config.dart';
import 'models.dart';

class AppState {
  const AppState({
    this.units = const [],
    this.entries = const [],
    this.language = 'system',
    this.currency = 'USD',
    this.isPro = false,
    this.extraUnitCredits = 0,
    this.onboardingDone = false,
    this.paywallSeen = false,
    this.firstUnitHelpSeen = false,
    this.paymentsSaved = 0,
    this.loaded = false,
  });

  final List<RentUnit> units;
  final List<MoneyEntry> entries;
  final String language;
  final String currency;
  final bool isPro;
  final int extraUnitCredits;
  final bool onboardingDone;
  final bool paywallSeen;
  final bool firstUnitHelpSeen;
  final int paymentsSaved;
  final bool loaded;

  int get unitLimit => AppConfig.freeUnits + extraUnitCredits;
  bool get canAddUnit => isPro || units.length < unitLimit;

  AppState copyWith({
    List<RentUnit>? units,
    List<MoneyEntry>? entries,
    String? language,
    String? currency,
    bool? isPro,
    int? extraUnitCredits,
    bool? onboardingDone,
    bool? paywallSeen,
    bool? firstUnitHelpSeen,
    int? paymentsSaved,
    bool? loaded,
  }) =>
      AppState(
        units: units ?? this.units,
        entries: entries ?? this.entries,
        language: language ?? this.language,
        currency: currency ?? this.currency,
        isPro: isPro ?? this.isPro,
        extraUnitCredits: extraUnitCredits ?? this.extraUnitCredits,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        paywallSeen: paywallSeen ?? this.paywallSeen,
        firstUnitHelpSeen: firstUnitHelpSeen ?? this.firstUnitHelpSeen,
        paymentsSaved: paymentsSaved ?? this.paymentsSaved,
        loaded: loaded ?? this.loaded,
      );
}

class AppStore extends Notifier<AppState> {
  static const _key = 'rentledger_state_v2';

  @override
  AppState build() => const AppState();

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      state = state.copyWith(
        isPro: prefs.getBool('pro_entitlement') ?? false,
        loaded: true,
      );
      return;
    }
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      state = AppState(
        units: [
          for (final u in (j['units'] as List? ?? []))
            RentUnit.fromJson((u as Map).cast<String, dynamic>()),
        ],
        entries: [
          for (final e in (j['entries'] as List? ?? []))
            MoneyEntry.fromJson((e as Map).cast<String, dynamic>()),
        ],
        language: '${j['language'] ?? 'system'}',
        currency: '${j['currency'] ?? 'USD'}',
        isPro: prefs.getBool('pro_entitlement') ?? false,
        extraUnitCredits: (j['extraUnitCredits'] as num?)?.toInt() ?? 0,
        onboardingDone: j['onboardingDone'] == true,
        paywallSeen: j['paywallSeen'] == true,
        firstUnitHelpSeen: j['firstUnitHelpSeen'] == true,
        paymentsSaved: (j['paymentsSaved'] as num?)?.toInt() ?? 0,
        loaded: true,
      );
    } catch (_) {
      state = state.copyWith(loaded: true);
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'units': [for (final u in state.units) u.toJson()],
        'entries': [for (final e in state.entries) e.toJson()],
        'language': state.language,
        'currency': state.currency,
        'extraUnitCredits': state.extraUnitCredits,
        'onboardingDone': state.onboardingDone,
        'paywallSeen': state.paywallSeen,
        'firstUnitHelpSeen': state.firstUnitHelpSeen,
        'paymentsSaved': state.paymentsSaved,
      }),
    );
  }

  void _set(AppState next) {
    state = next;
    _save();
  }

  void setLanguage(String v) => _set(state.copyWith(language: v));
  void setCurrency(String v) => _set(state.copyWith(currency: v));
  void setPro(bool v) => _set(state.copyWith(isPro: v));
  void finishOnboarding() => _set(state.copyWith(onboardingDone: true));
  void markPaywallSeen() => _set(state.copyWith(paywallSeen: true));
  void markFirstUnitHelpSeen() =>
      _set(state.copyWith(firstUnitHelpSeen: true));
  void grantExtraUnit() =>
      _set(state.copyWith(extraUnitCredits: state.extraUnitCredits + 1));

  void upsertUnit(RentUnit unit) {
    final units = [...state.units];
    final i = units.indexWhere((u) => u.id == unit.id);
    if (i >= 0) {
      units[i] = unit;
    } else {
      units.add(unit);
    }
    _set(state.copyWith(units: units));
  }

  void deleteUnit(String id) => _set(state.copyWith(
        units: state.units.where((u) => u.id != id).toList(),
        entries: state.entries.where((e) => e.unitId != id).toList(),
      ));

  void upsertEntry(MoneyEntry entry, {bool countPayment = false}) {
    final entries = [...state.entries];
    final i = entries.indexWhere((e) => e.id == entry.id);
    if (i >= 0) {
      entries[i] = entry;
    } else {
      entries.add(entry);
    }
    _set(state.copyWith(
      entries: entries,
      paymentsSaved:
          countPayment ? state.paymentsSaved + 1 : state.paymentsSaved,
    ));
  }

  void deleteEntry(String id) => _set(state.copyWith(
        entries: state.entries.where((e) => e.id != id).toList(),
      ));

  void replaceAll(List<RentUnit> units, List<MoneyEntry> entries) =>
      _set(state.copyWith(units: units, entries: entries));

  Future<void> deleteAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    state = AppState(
      isPro: state.isPro,
      language: state.language,
      currency: state.currency,
      onboardingDone: true,
      paywallSeen: true,
      loaded: true,
    );
    await _save();
  }
}

final appStoreProvider = NotifierProvider<AppStore, AppState>(AppStore.new);

String newId() => DateTime.now().microsecondsSinceEpoch.toString();
