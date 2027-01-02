import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'core/ads.dart';
import 'core/app_config.dart';
import 'core/clock.dart';
import 'core/store.dart';
import 'ui/artwork.dart';
import 'ui/helpers.dart';
import 'ui/paywall.dart';
import 'ui/screens.dart';
import 'ui/wizards.dart';

class RentLedgerApp extends ConsumerStatefulWidget {
  const RentLedgerApp({super.key});

  @override
  ConsumerState<RentLedgerApp> createState() => _RentLedgerAppState();
}

class _RentLedgerAppState extends ConsumerState<RentLedgerApp> {
  // Created once: recreating the router on a state change would reset the
  // navigation stack and pop any open wizard.
  late final GoRouter _router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => const _RootGate(),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStoreProvider);
    final arabic = state.language == 'ar' ||
        (state.language == 'system' &&
            WidgetsBinding.instance.platformDispatcher.locale.languageCode ==
                'ar');
    return MaterialApp.router(
      title: arabic ? AppConfig.appNameAr : AppConfig.appNameEn,
      debugShowCheckedModeBanner: false,
      locale: Locale(arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Almarai',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF14532D),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F5F0),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.grey.shade600,
            disabledForegroundColor: Colors.white,
          ),
        ),

        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade200),
          ),
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(fontSize: 16),
          bodyLarge: TextStyle(fontSize: 18),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Almarai',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF14532D),
          brightness: Brightness.dark,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.grey.shade600,
            disabledForegroundColor: Colors.white,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade800),
          ),
        ),
      ),
      routerConfig: _router,
    );
  }
}

/// Onboarding: one idea per page, then language, then currency, then the
/// paywall once.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _step = 0;

  Future<void> _finish() async {
    final store = ref.read(appStoreProvider.notifier);
    store.finishOnboarding();
    if (!ref.read(appStoreProvider).paywallSeen) {
      store.markPaywallSeen();
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PaywallPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.s;
    final state = ref.watch(appStoreProvider);
    final store = ref.read(appStoreProvider.notifier);
    final pages = <(String, String, Widget)>[
      (s.onboard1T, s.onboard1B, const SkylineArt(height: 210)),
      (
        s.onboard2T,
        s.onboard2B,
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HouseBadge(seed: 1, size: 90),
            SizedBox(width: 16),
            HouseBadge(seed: 3, size: 90),
            SizedBox(width: 16),
            HouseBadge(seed: 0, size: 90),
          ],
        ),
      ),
      (
        s.onboard3T,
        s.onboard3B,
        const Center(child: DonutChart(values: [5, 3, 2, 4])),
      ),
      (
        s.chooseLanguage,
        '',
        ChoiceChips(
          options: const [
            ('system', 'System'),
            ('en', 'English'),
            ('ar', 'العربية'),
          ],
          selected: state.language,
          onPick: store.setLanguage,
        ),
      ),
      (
        s.chooseCurrency,
        '',
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in AppConfig.currencies)
              ChoiceChip(
                label: Text(
                  c,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                selected: state.currency == c,
                onSelected: (_) => store.setCurrency(c),
              ),
          ],
        ),
      ),
    ];
    final page = pages[_step];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (var i = 0; i < pages.length; i++)
                    Expanded(
                      child: Container(
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i <= _step
                              ? palette[0]
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 34),
              page.$3,
              const SizedBox(height: 30),
              Text(
                page.$1,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  height: 1.25,
                ),
              ),
              if (page.$2.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  page.$2,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, height: 1.45),
                ),
              ],
              const Spacer(),
              BigButton(
                label: _step == pages.length - 1 ? s.start : s.next,
                icon: Icons.arrow_forward,
                onPressed: () {
                  if (_step < pages.length - 1) {
                    setState(() => _step++);
                  } else {
                    unawaited(_finish());
                  }
                },
              ),
              if (_step < 3)
                TextButton(
                  onPressed: () => setState(() => _step = 3),
                  child: Text(s.skip, style: const TextStyle(fontSize: 16)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shell with compact bottom bar, banner above it, and double-press back to
/// exit on home. Back from another tab returns home first.
class RootShell extends ConsumerStatefulWidget {
  const RootShell({super.key});

  @override
  ConsumerState<RootShell> createState() => _RootShellState();
}

class _RootShellState extends ConsumerState<RootShell> {
  int _index = 0;
  DateTime? _lastBack;

  @override
  Widget build(BuildContext context) {
    final s = ref.s;
    final pages = [
      const HomePage(),
      const UnitsPage(),
      const MoneyPage(),
      const ReportsPage(),
      const SettingsPage(),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_index != 0) {
          setState(() => _index = 0);
          return;
        }
        final now = appNow();
        if (_lastBack != null &&
            now.difference(_lastBack!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBack = now;
        toast(context, s.pressBackAgain);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(index: _index, children: pages),
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BannerSlot(),
            NavigationBar(
              height: 64,
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home),
                  label: s.home,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.apartment_outlined),
                  selectedIcon: const Icon(Icons.apartment),
                  label: s.units,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.payments_outlined),
                  selectedIcon: const Icon(Icons.payments),
                  label: s.money,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.insights_outlined),
                  selectedIcon: const Icon(Icons.insights),
                  label: s.reports,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.settings_outlined),
                  selectedIcon: const Icon(Icons.settings),
                  label: s.settings,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


/// Watches the store itself so finishing onboarding swaps to the shell
/// without recreating the router.
class _RootGate extends ConsumerWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStoreProvider);
    if (!state.loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return state.onboardingDone
        ? const RootShell()
        : const OnboardingPage();
  }
}
