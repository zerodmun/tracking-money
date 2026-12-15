import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_strings.dart';
import '../../../core/utils/date_utils.dart';
import '../../authentication/application/auth_controller.dart';
import '../../authentication/presentation/auth_page.dart';
import '../../categories/application/category_controller.dart';
import '../../categories/presentation/categories_page.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../imports/presentation/import_wizard_page.dart';
import '../../reports/application/report_controller.dart';
import '../../synchronization/application/sync_controller.dart';
import '../../transactions/application/transaction_controller.dart';
import '../application/settings_controller.dart';

/// Reference-style Profile & Settings Hub with Midnight Navy header +
/// 4 clean main menu cards (Akun, Data, Tampilan, Informasi) + Kategori shortcut.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final authCtrl = context.watch<AuthController>();
    final catCtrl = context.watch<CategoryController>();
    final txCtrl = context.watch<TransactionController>();
    final syncCtrl = context.watch<SyncController>();
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final email = authCtrl.email ?? s.accountStatusOffline;
    final rawName = (authCtrl.email?.split('@').first ?? AppConstants.appName)
        .replaceAll(RegExp(r'[._-]+'), ' ')
        .trim();
    final name = rawName.isEmpty
        ? AppConstants.appName
        : rawName
            .split(RegExp(r'\s+'))
            .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
            .join(' ');

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          children: [
            // Profile Header Card (Indigo gradient in light mode, slate in dark mode)
            Container(
              padding: const EdgeInsets.all(20),
              decoration:
                  AppTheme.brandHeroDecoration(brightness, borderRadius: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppTheme.brandAccent(brightness)
                                  .withValues(alpha: 0.30)
                              : Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'T',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.72),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _ProfileStat(
                        value: '${txCtrl.items.length}',
                        label: s.navTransactions,
                      ),
                      const SizedBox(width: 10),
                      _ProfileStat(
                        value: '${catCtrl.categories.length}',
                        label: s.navCategories,
                      ),
                      const SizedBox(width: 10),
                      _ProfileStat(
                        value: '${syncCtrl.pendingCount}',
                        label: s.pending,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 4 Main Menu Cards + Kategori
            _SettingsMenuCard(
              icon: Icons.person_outline_rounded,
              iconColor: const Color(0xFF5B5CE6),
              title: s.menuAccount,
              subtitle: authCtrl.isSignedIn
                  ? (authCtrl.email ?? s.menuAccountSub)
                  : s.menuAccountSub,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AccountSettingsPage()),
              ),
            ),
            const SizedBox(height: 10),
            _SettingsMenuCard(
              icon: Icons.category_outlined,
              iconColor: const Color(0xFFF59E0B),
              title: s.navCategories,
              subtitle: s.categoriesSummary(
                catCtrl.expenseCategories.length,
                catCtrl.incomeCategories.length,
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CategoriesPage()),
              ),
            ),
            const SizedBox(height: 10),
            _SettingsMenuCard(
              icon: Icons.table_chart_outlined,
              iconColor: const Color(0xFF0EA5E9),
              title: s.menuData,
              subtitle: s.menuDataSub,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DataSettingsPage()),
              ),
            ),
            const SizedBox(height: 10),
            _SettingsMenuCard(
              icon: Icons.palette_outlined,
              iconColor: const Color(0xFF8B5CF6),
              title: s.menuAppearance,
              subtitle: s.menuAppearanceSub,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AppearanceSettingsPage(),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _SettingsMenuCard(
              icon: Icons.info_outline_rounded,
              iconColor: const Color(0xFF10B981),
              title: s.menuInfo,
              subtitle: s.menuInfoSub,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const InfoSettingsPage()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String value;
  final String label;

  const _ProfileStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.14),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsMenuCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsMenuCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      color: isDark ? null : AppTheme.lightSettingsCardBg,
      shape: isDark
          ? null
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(
                color: AppTheme.lightSettingsCardBorder,
                width: 1,
              ),
            ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        onTap: onTap,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 21),
        ),
        title: Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

// =============================================================================
// 1. Sub-page: Akun (Account & Cloud Sync)
// =============================================================================
class AccountSettingsPage extends StatelessWidget {
  const AccountSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final settingsCtrl = context.watch<SettingsController>();
    final authCtrl = context.watch<AuthController>();
    final syncCtrl = context.watch<SyncController>();

    return Scaffold(
      appBar: AppBar(title: Text(s.menuAccount)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.brandAccent(Theme.of(context).brightness)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      authCtrl.isSignedIn
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_off_rounded,
                      color: AppTheme.brandAccent(Theme.of(context).brightness),
                      size: 21,
                    ),
                  ),
                  title: Text(
                    authCtrl.isSignedIn
                        ? (authCtrl.email ?? s.accountStatusConnected)
                        : s.accountStatusOffline,
                  ),
                  subtitle: Text(
                    authCtrl.isSignedIn
                        ? '${s.pendingSyncLabel}: ${syncCtrl.pendingCount}'
                            '${syncCtrl.lastSyncAt != null ? ' • ${s.lastSyncLabel}: ${AppDateUtils.formatShort(DateTime.fromMillisecondsSinceEpoch(syncCtrl.lastSyncAt!), locale: s.localeTag)}' : ''}'
                        : s.menuAccountSub,
                  ),
                  trailing: authCtrl.isSignedIn
                      ? null
                      : FilledButton.tonal(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AuthPage(),
                              ),
                            );
                          },
                          child: Text(s.signIn),
                        ),
                ),
                if (authCtrl.isSignedIn) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: syncCtrl.isSyncing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded),
                    title: Text(s.syncNow),
                    subtitle: syncCtrl.lastError != null
                        ? Text(
                            syncCtrl.lastError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          )
                        : Text(s.syncNowSub),
                    onTap: syncCtrl.isSyncing
                        ? null
                        : () async {
                            final result =
                                await syncCtrl.syncNow(uid: authCtrl.uid!);
                            if (!context.mounted) return;
                            if (result != null) {
                              await Future.wait([
                                context
                                    .read<TransactionController>()
                                    .loadInitial(),
                                context.read<DashboardController>().refresh(),
                                context.read<ReportController>().loadReport(),
                              ]);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '↑${result.uploadedTransactions} / ↓${result.downloadedTransactions}',
                                  ),
                                ),
                              );
                            }
                          },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    value: settingsCtrl.settings.autoSync,
                    title: Text(s.autoSync),
                    subtitle: Text(s.autoSyncSub),
                    onChanged: settingsCtrl.setAutoSync,
                  ),
                ],
              ],
            ),
          ),
          if (authCtrl.isSignedIn) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                side: BorderSide(
                  color: Theme.of(context)
                      .colorScheme
                      .error
                      .withValues(alpha: 0.4),
                ),
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: Text(s.signOut),
              onPressed: () => _confirmLogout(context, authCtrl, s),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmLogout(
    BuildContext context,
    AuthController authCtrl,
    AppStrings s,
  ) async {
    final syncCtrl = context.read<SyncController>();
    final pending = syncCtrl.pendingCount;
    final message = pending > 0
        ? '${s.signOutDialogBody}${s.signOutPendingWarning(pending)}'
        : s.signOutDialogBody;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.signOutDialogTitle),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.signOut),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await authCtrl.logout();
      if (!context.mounted) return;
      await Future.wait([
        context.read<CategoryController>().loadCategories(),
        context.read<TransactionController>().loadInitial(),
        context.read<DashboardController>().refresh(),
        context.read<ReportController>().loadReport(),
        context.read<SyncController>().refreshStatus(),
      ]);
      if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }
}

// =============================================================================
// 2. Sub-page: Data (Import & Export Spreadsheet)
// =============================================================================
class DataSettingsPage extends StatelessWidget {
  const DataSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.menuData)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_file_rounded),
                  title: Text(s.importSpreadsheet),
                  subtitle: Text(s.importSpreadsheetSub),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ImportWizardPage(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.table_chart_outlined),
                  title: Text(s.exportAllXlsx),
                  subtitle: Text(s.exportAllXlsxSub),
                  trailing: const Icon(Icons.download_rounded),
                  onTap: () => _exportAll(context, 'xlsx'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(s.exportAllCsv),
                  subtitle: Text(s.exportAllCsvSub),
                  trailing: const Icon(Icons.download_rounded),
                  onTap: () => _exportAll(context, 'csv'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportAll(BuildContext context, String format) async {
    final s = AppStrings.of(context);
    try {
      final res = await context.read<ReportController>().exportCurrentReport(
            format: format,
            saveToDevice: true,
            exportAllTransactions: true,
          );
      if (!context.mounted) return;
      if (res != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.exportSuccess(res))),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.exportFailed(e))),
      );
    }
  }
}

// =============================================================================
// 3. Sub-page: Tampilan (Theme, Material You, Language: System / ID / EN)
// =============================================================================
class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final settingsCtrl = context.watch<SettingsController>();
    final settings = settingsCtrl.settings;

    return Scaffold(
      appBar: AppBar(title: Text(s.menuAppearance)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.appTheme,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text(s.themeSystem),
                              icon: const Icon(Icons.brightness_auto_rounded),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text(s.themeLight),
                              icon: const Icon(Icons.light_mode_rounded),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text(s.themeDark),
                              icon: const Icon(Icons.dark_mode_rounded),
                            ),
                          ],
                          selected: {settings.themeMode},
                          onSelectionChanged: (sel) =>
                              settingsCtrl.setThemeMode(sel.first),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: settings.useDynamicColor,
                  title: Text(s.dynamicColor),
                  subtitle: Text(s.dynamicColorSub),
                  onChanged: settingsCtrl.setUseDynamicColor,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.language,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.languageSub,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: 'system',
                          label: Text(s.langSystem),
                        ),
                        ButtonSegment(
                          value: 'id',
                          label: Text(s.langIndonesian),
                        ),
                        ButtonSegment(
                          value: 'en',
                          label: Text(s.langEnglish),
                        ),
                      ],
                      selected: {settings.locale},
                      onSelectionChanged: (sel) =>
                          settingsCtrl.setLanguage(sel.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. Sub-page: Informasi (App Info & Storage)
// =============================================================================
class InfoSettingsPage extends StatelessWidget {
  const InfoSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.menuInfo)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.currency_exchange_rounded),
                  title: Text(s.currencyLocale),
                  subtitle: Text(s.currencyLocaleSub),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.storage_rounded),
                  title: Text(s.primaryStorage),
                  subtitle: const Text(
                    'SQLite Offline-First (${AppConstants.databaseName})',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text(AppConstants.appName),
                  subtitle: Text(s.appVersionSub),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
