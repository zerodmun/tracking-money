import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_strings.dart';
import 'features/authentication/application/auth_controller.dart';
import 'features/authentication/presentation/auth_page.dart';
import 'features/categories/application/category_controller.dart';
import 'features/dashboard/application/dashboard_controller.dart';
import 'features/dashboard/presentation/dashboard_page.dart';
import 'features/reports/application/report_controller.dart';
import 'features/reports/presentation/reports_page.dart';
import 'features/settings/application/settings_controller.dart';
import 'features/settings/presentation/settings_page.dart';
import 'features/synchronization/application/sync_controller.dart';
import 'features/transactions/application/transaction_controller.dart';
import 'features/transactions/presentation/transaction_form_page.dart';
import 'features/transactions/presentation/transactions_page.dart';

class TrackingMoneyApp extends StatelessWidget {
  const TrackingMoneyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settingsCtrl = context.watch<SettingsController>();
    final authCtrl = context.watch<AuthController>();
    final dynamicSeed = settingsCtrl.dynamicSeedColor;

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      locale: settingsCtrl.resolvedLocale,
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],
      localeResolutionCallback: (deviceLocale, supportedLocales) {
        if (deviceLocale?.languageCode.toLowerCase() == 'en') {
          return const Locale('en', 'US');
        }
        return const Locale('id', 'ID');
      },
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.buildLight(dynamicSeed: dynamicSeed),
      darkTheme: AppTheme.buildDark(dynamicSeed: dynamicSeed),
      themeMode: settingsCtrl.settings.themeMode,
      home: authCtrl.isSignedIn
          ? const MainNavigationShell()
          : const AuthPage(isGate: true),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _selectedIndex = 0;
  DateTime? _lastBackPressedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncAfterEntry());
  }

  Future<void> _syncAfterEntry() async {
    if (!mounted) return;
    // Always refresh local controllers first so account switches immediately show clean data
    await Future.wait([
      context.read<CategoryController>().loadCategories(),
      context.read<TransactionController>().loadInitial(),
      context.read<DashboardController>().refresh(),
      context.read<ReportController>().loadReport(),
      context.read<SyncController>().refreshStatus(),
    ]);

    if (!mounted) return;
    final auth = context.read<AuthController>();
    final settings = context.read<SettingsController>().settings;
    if (!auth.isSignedIn || !auth.firebaseAvailable || !settings.autoSync) {
      return;
    }
    final uid = auth.uid;
    if (uid == null) return;

    await auth.linkLocalDataToCurrentAccount();
    if (!mounted) return;
    final syncCtrl = context.read<SyncController>();
    syncCtrl.setRefreshingAfterSync(true);
    try {
      final result = await syncCtrl.syncNow(uid: uid);
      if (!mounted || result == null) return;

      if (result.downloadedTransactions > 0 ||
          result.downloadedCategories > 0) {
        await Future.wait([
          context.read<CategoryController>().loadCategories(),
          context.read<TransactionController>().loadInitial(),
          context.read<DashboardController>().refresh(),
          context.read<ReportController>().loadReport(),
        ]);
      }
    } finally {
      syncCtrl.setRefreshingAfterSync(false);
    }
  }

  void _handleBackAttempt() {
    // If on another tab, return to Home tab first
    if (_selectedIndex != 0) {
      setState(() => _selectedIndex = 0);
      return;
    }
    final now = DateTime.now();
    if (_lastBackPressedAt != null &&
        now.difference(_lastBackPressedAt!) <= const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBackPressedAt = now;
    final s = AppStrings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(s.pressBackAgainToExit),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF161B22) : Colors.white;
    final accent = AppTheme.brandAccent(Theme.of(context).brightness);
    final onAccent = isDark ? const Color(0xFF06201D) : Colors.white;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackAttempt();
      },
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _selectedIndex,
          children: const [
            DashboardPage(),
            TransactionsPage(),
            ReportsPage(),
            SettingsPage(),
          ],
        ),
        // #06 Center FAB: bold circular FAB docked in a notched BottomAppBar
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: SizedBox(
          width: 60,
          height: 60,
          child: FloatingActionButton(
            tooltip: s.fabAdd,
            backgroundColor: accent,
            foregroundColor: onAccent,
            elevation: 6,
            shape: const CircleBorder(),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const TransactionFormPage(),
                ),
              );
            },
            child: const Icon(Icons.add_rounded, size: 30),
          ),
        ),
        bottomNavigationBar: BottomAppBar(
          color: barBg,
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          shadowColor: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
          shape: const CircularNotchedRectangle(),
          notchMargin: 8,
          padding: EdgeInsets.zero,
          height: 66,
          child: Row(
            children: [
              _NavTabItem(
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                label: s.navHome,
                selected: _selectedIndex == 0,
                activeColor: accent,
                onTap: () => setState(() => _selectedIndex = 0),
              ),
              _NavTabItem(
                icon: Icons.receipt_outlined,
                selectedIcon: Icons.receipt_rounded,
                label: s.navTransactions,
                selected: _selectedIndex == 1,
                activeColor: accent,
                onTap: () => setState(() => _selectedIndex = 1),
              ),
              const SizedBox(width: 72),
              _NavTabItem(
                icon: Icons.pie_chart_outline_rounded,
                selectedIcon: Icons.pie_chart_rounded,
                label: s.navReports,
                selected: _selectedIndex == 2,
                activeColor: accent,
                onTap: () => setState(() => _selectedIndex = 2),
              ),
              _NavTabItem(
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
                label: s.navSettings,
                selected: _selectedIndex == 3,
                activeColor: accent,
                onTap: () => setState(() => _selectedIndex = 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _NavTabItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final inactiveColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final color = selected ? activeColor : inactiveColor;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? selectedIcon : icon, color: color, size: 23),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
