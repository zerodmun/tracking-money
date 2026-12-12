import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/import_models.dart';
import '../../authentication/application/auth_controller.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../reports/application/report_controller.dart';
import '../../synchronization/application/sync_controller.dart';
import '../../transactions/application/transaction_controller.dart';
import '../application/import_controller.dart';

class ImportWizardPage extends StatefulWidget {
  const ImportWizardPage({super.key});

  @override
  State<ImportWizardPage> createState() => _ImportWizardPageState();
}

class _ImportWizardPageState extends State<ImportWizardPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ImportController>().loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<ImportController>();
    final wb = ctrl.workbook;
    final sheet = ctrl.activeSheet;
    final summary = ctrl.validationSummary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Impor Spreadsheet'),
        actions: [
          if (wb != null)
            TextButton(
              onPressed: ctrl.isBusy ? null : ctrl.resetWizard,
              child: const Text('Ganti File'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: [
          if (ctrl.error != null) ...[
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ctrl.error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Step 1: Pick file
          if (wb == null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.upload_file_rounded,
                      size: 48,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Impor Data dari Excel / CSV / Google Sheets',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pilih file .xlsx atau .csv. Data yang sudah ada tidak akan ditimpa, duplikat otomatis dideteksi, dan baris yang tidak valid akan dilaporkan sebelum disimpan.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: ctrl.isBusy ? null : ctrl.pickAndParseFile,
                      icon: ctrl.isBusy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.folder_open_rounded),
                      label: const Text('Pilih File (.xlsx / .csv)'),
                    ),
                  ],
                ),
              ),
            ),
            if (ctrl.history.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Riwayat Impor Terakhir',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...ctrl.history.map((h) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: Icon(
                          h.status == 'failed'
                              ? Icons.error_outline_rounded
                              : Icons.check_circle_outline_rounded,
                          color: h.status == 'failed'
                              ? Theme.of(context).colorScheme.error
                              : context.appColors.income,
                        ),
                        title: Text(
                          '${h.fileName}${h.sheetName != null ? ' (${h.sheetName})' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          'Impor: ${h.importedRows} • Duplikat: ${h.duplicateRows} • Ditolak: ${h.rejectedRows}\n'
                          '${AppDateUtils.formatShort(DateTime.fromMillisecondsSinceEpoch(h.createdAt))}',
                        ),
                      ),
                    ),
                  )),
            ],
          ] else if (sheet != null) ...[
            // File & Sheet Selector
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.description_outlined),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            wb.fileName,
                            style: Theme.of(context).textTheme.titleSmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Chip(label: Text(wb.format.toUpperCase())),
                      ],
                    ),
                    if (wb.sheets.length > 1) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<int>(
                        initialValue: ctrl.selectedSheetIndex,
                        decoration: const InputDecoration(
                          labelText: 'Pilih Worksheet',
                        ),
                        items: List.generate(
                          wb.sheets.length,
                          (i) => DropdownMenuItem(
                            value: i,
                            child: Text(
                              '${wb.sheets[i].name} (${wb.sheets[i].rows.length} baris)',
                            ),
                          ),
                        ),
                        onChanged: (idx) {
                          if (idx != null) ctrl.selectSheet(idx);
                        },
                      ),
                    ] else
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Sheet: ${sheet.name} • ${sheet.rows.length} baris data',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    if (sheet.rawRows.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: sheet.headerRowIndex,
                        isDense: true,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Baris Header (Judul Kolom)',
                        ),
                        items: [
                          const DropdownMenuItem<int>(
                            value: -1,
                            child: Text('Tanpa Header (semua baris adalah data)'),
                          ),
                          ...List.generate(
                            sheet.rawRows.length.clamp(0, 10),
                            (i) {
                              final preview = sheet.rawRows[i]
                                  .where((c) => c.trim().isNotEmpty)
                                  .take(3)
                                  .join(' | ');
                              return DropdownMenuItem<int>(
                                value: i,
                                child: Text(
                                  'Baris ${i + 1}${preview.isNotEmpty ? ': $preview' : ' (kosong)'}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            },
                          ),
                        ],
                        onChanged: (idx) {
                          if (idx != null) ctrl.setHeaderRowIndex(idx);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Step 2: Column Mapping
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pemetaan Kolom',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pilih kolom dari file Anda. Wajib: Tanggal, Deskripsi, serta (Pemasukan/Pengeluaran) atau (Nominal).',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    _ColumnDropdown(
                      label: 'Tanggal *',
                      sheet: sheet,
                      value: ctrl.mapping.dateColumn,
                      onChanged: (v) => ctrl.updateMapping(
                        v == null
                            ? ctrl.mapping.copyWith(clearDate: true)
                            : ctrl.mapping.copyWith(dateColumn: v),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Deskripsi / Keterangan *',
                      sheet: sheet,
                      value: ctrl.mapping.descriptionColumn,
                      onChanged: (v) => ctrl.updateMapping(
                        v == null
                            ? ctrl.mapping.copyWith(clearDescription: true)
                            : ctrl.mapping.copyWith(descriptionColumn: v),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Kategori (Opsional)',
                      sheet: sheet,
                      value: ctrl.mapping.categoryColumn,
                      onChanged: (v) => ctrl.updateMapping(
                        v == null
                            ? ctrl.mapping.copyWith(clearCategory: true)
                            : ctrl.mapping.copyWith(categoryColumn: v),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Kolom Pemasukan (Jika terpisah)',
                      sheet: sheet,
                      value: ctrl.mapping.incomeColumn,
                      onChanged: (v) => ctrl.updateMapping(
                        v == null
                            ? ctrl.mapping.copyWith(clearIncome: true)
                            : ctrl.mapping.copyWith(incomeColumn: v),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Kolom Pengeluaran (Jika terpisah)',
                      sheet: sheet,
                      value: ctrl.mapping.expenseColumn,
                      onChanged: (v) => ctrl.updateMapping(
                        v == null
                            ? ctrl.mapping.copyWith(clearExpense: true)
                            : ctrl.mapping.copyWith(expenseColumn: v),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Kolom Nominal Tunggal (Alternatif)',
                      sheet: sheet,
                      value: ctrl.mapping.amountColumn,
                      onChanged: (v) => ctrl.updateMapping(
                        v == null
                            ? ctrl.mapping.copyWith(clearAmount: true)
                            : ctrl.mapping.copyWith(amountColumn: v),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Kolom Tipe Transaksi (Opsional)',
                      sheet: sheet,
                      value: ctrl.mapping.typeColumn,
                      onChanged: (v) => ctrl.updateMapping(
                        v == null
                            ? ctrl.mapping.copyWith(clearType: true)
                            : ctrl.mapping.copyWith(typeColumn: v),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ColumnDropdown(
                      label: 'Catatan (Opsional)',
                      sheet: sheet,
                      value: ctrl.mapping.notesColumn,
                      onChanged: (v) => ctrl.updateMapping(
                        v == null
                            ? ctrl.mapping.copyWith(clearNotes: true)
                            : ctrl.mapping.copyWith(notesColumn: v),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: ctrl.mapping.hasMinimumRequiredColumns &&
                              !ctrl.isBusy
                          ? () => ctrl.validateActiveSheet(
                                userId: context.read<AuthController>().uid,
                              )
                          : null,
                      icon: const Icon(Icons.fact_check_outlined),
                      label: const Text('Validasi & Pratinjau Data'),
                    ),
                  ],
                ),
              ),
            ),

            // Step 3 & 4: Validation Summary, Rejected Rows, Preview & Confirm
            if (summary != null) ...[
              const SizedBox(height: 16),
              _ValidationSummarySection(
                summary: summary,
                isBusy: ctrl.isBusy,
                onConfirm: () => _confirmAndCommit(context, ctrl, summary),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _confirmAndCommit(
    BuildContext context,
    ImportController ctrl,
    ImportValidationSummary summary,
  ) async {
    final validCount = summary.validRows.length;
    if (validCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada baris valid baru untuk diimpor.'),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Impor'),
        content: Text(
          'Simpan $validCount transaksi valid ke database lokal?\n\n'
          '• Duplikat dilewati: ${summary.duplicateRows.length}\n'
          '• Baris ditolak: ${summary.rejectedRows.length}\n\n'
          'Data lama tidak akan ditimpa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Impor Sekarang'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final record = await ctrl.commitValidatedImport();
    if (!context.mounted) return;
    if (record != null) {
      await Future.wait([
        context.read<TransactionController>().loadInitial(),
        context.read<DashboardController>().refresh(),
        context.read<ReportController>().loadReport(),
        context.read<SyncController>().refreshStatus(),
      ]);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Berhasil mengimpor ${record.importedRows} transaksi dari "${record.sheetName ?? record.fileName}".',
          ),
        ),
      );
      // Re-validate so user sees updated duplicate state or can pick another sheet
      final authCtrl = context.read<AuthController>();
      await ctrl.validateActiveSheet(userId: authCtrl.uid);

      // Trigger background cloud sync if signed in
      if (context.mounted && authCtrl.isSignedIn && authCtrl.uid != null) {
        context.read<SyncController>().syncNow(uid: authCtrl.uid!);
      }
    }
  }
}

class _ColumnDropdown extends StatelessWidget {
  final String label;
  final SpreadsheetSheet sheet;
  final int? value;
  final ValueChanged<int?> onChanged;

  const _ColumnDropdown({
    required this.label,
    required this.sheet,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final headers = sheet.headers;
    return DropdownButtonFormField<int?>(
      initialValue: (value != null && value! < headers.length) ? value : null,
      isDense: true,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem<int?>(
          value: null,
          child: Text('— Tidak dipetakan —'),
        ),
        ...List.generate(
          headers.length,
          (i) {
            final headerName =
                headers[i].isEmpty ? 'Kolom ${i + 1}' : headers[i];
            final sample = sheet.sampleValueForColumn(i);
            final display = sample.isNotEmpty
                ? '$headerName (cth: $sample)'
                : headerName;
            return DropdownMenuItem<int?>(
              value: i,
              child: Text(
                display,
                overflow: TextOverflow.ellipsis,
              ),
            );
          },
        ),
      ],
      onChanged: onChanged,
    );
  }
}

class _ValidationSummarySection extends StatelessWidget {
  final ImportValidationSummary summary;
  final bool isBusy;
  final VoidCallback onConfirm;

  const _ValidationSummarySection({
    required this.summary,
    required this.isBusy,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final cs = Theme.of(context).colorScheme;
    final valid = summary.validRows;
    final duplicates = summary.duplicateRows;
    final rejected = summary.rejectedRows;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ringkasan Validasi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _CountPill(
                      label: 'Valid',
                      count: valid.length,
                      color: appColors.income,
                    ),
                    const SizedBox(width: 8),
                    _CountPill(
                      label: 'Duplikat',
                      count: duplicates.length,
                      color: cs.tertiary,
                    ),
                    const SizedBox(width: 8),
                    _CountPill(
                      label: 'Ditolak',
                      count: rejected.length,
                      color: appColors.expense,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: valid.isEmpty || isBusy ? null : onConfirm,
                  icon: const Icon(Icons.save_alt_rounded),
                  label: Text('Impor ${valid.length} Transaksi Valid'),
                ),
              ],
            ),
          ),
        ),

        if (rejected.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: ExpansionTile(
              initiallyExpanded: true,
              leading: Icon(Icons.warning_amber_rounded, color: appColors.expense),
              title: Text('Baris Ditolak (${rejected.length})'),
              children: rejected
                  .take(30)
                  .map((r) => ListTile(
                        dense: true,
                        title: Text(
                          'Baris ${r.rowNumber}: ${r.reason ?? 'Tidak valid'}',
                          style: TextStyle(color: appColors.expense),
                        ),
                        subtitle: Text(
                          '${r.rawDate ?? '-'} | ${r.rawDescription ?? '-'} | ${r.rawAmount ?? '-'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
            ),
          ),
        ],

        if (valid.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pratinjau Data Valid (maks. 20 baris pertama)',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  ...valid.take(20).map((row) {
                    final tx = row.transaction!;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        tx.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(AppDateUtils.formatFull(tx.date)),
                      trailing: Text(
                        CurrencyFormatter.formatIdr(
                          tx.isIncome ? tx.amount : -tx.amount,
                          showSign: true,
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color:
                              tx.isIncome ? appColors.income : appColors.expense,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CountPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _CountPill({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
